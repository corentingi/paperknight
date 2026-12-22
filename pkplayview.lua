-- Play screen (ADR-0020): a game against Stockfish or between two players
-- (face to face: Black's pieces upside down), on the board + panel +
-- buttons screen of the studies and the drill (pkboardscreen.lua). The game
-- logic is pkplay.lua, the new game dialog pkplaysetup.lua. The game in
-- progress is saved after each move and comes back when Play is opened.
-- Clocks run from a move to the next: a take-back or reopening the game
-- pauses them until the next move.
local ButtonDialog = require("ui/widget/buttondialog")
local ButtonTable = require("ui/widget/buttontable")
local ConfirmBox = require("ui/widget/confirmbox")
local Device = require("device")
local CenterContainer = require("ui/widget/container/centercontainer")
local Font = require("ui/font")
local FrameContainer = require("ui/widget/container/framecontainer")
local Geometry = require("ui/geometry")
local GestureRange = require("ui/gesturerange")
local ImageWidget = require("ui/widget/imagewidget")
local LeftContainer = require("ui/widget/container/leftcontainer")
local RightContainer = require("ui/widget/container/rightcontainer")
local TextWidget = require("ui/widget/textwidget")
local HorizontalGroup = require("ui/widget/horizontalgroup")
local HorizontalSpan = require("ui/widget/horizontalspan")
local VerticalGroup = require("ui/widget/verticalgroup")
local Widget = require("ui/widget/widget")
local VerticalSpan = require("ui/widget/verticalspan")
local Blitbuffer = require("ffi/blitbuffer")
local InfoMessage = require("ui/widget/infomessage")
local InputContainer = require("ui/widget/container/inputcontainer")
local InputDialog = require("ui/widget/inputdialog")
local Size = require("ui/size")
local TitleBar = require("ui/widget/titlebar")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local _ = require("pkgettext")
local T = require("ffi/util").template
local Screen = Device.screen

local PkEngine = require("pkengine")
local PkNav = require("pknav")
local PkOpeningNames = require("pkopeningnames")
local PkPlay = require("pkplay")
local PkPlaySetup = require("pkplaysetup")
local PkProgress = require("pkprogress")
local PkRefresh = require("pkrefresh")
local PkSide = require("pkside")
local Timer = require("pktimer")

local PkPlayView = InputContainer:extend{
    name = "paperknight_game", -- (PkNav: a Paperknight screen)
    covers_fullscreen = true,
    engine_path = nil, -- default: bin/stockfish (tests give a fake engine)
}
-- board + text panel + buttons, the panel's text and refreshes (pkboardscreen.lua)
require("pkboardscreen").mixin(PkPlayView)

-- Remembered choices and the game in progress (progress.sqlite)

--- Opens Play: the game in progress if there is one, else a new game with
-- the last settings and the new game dialog over it. `opts`: { engine_path }.
function PkPlayView.show(opts)
    local view = PkPlayView:new(opts or {})
    UIManager:show(view)
    if not view.resumed then view:showSetup() end
    return view
end

function PkPlayView:init()
    self.dimen = Geometry:new{ x = 0, y = 0, w = Screen:getWidth(), h = Screen:getHeight() }
    if Device:hasKeys() then
        self.key_events = { Close = { { Device.input.group.Back } } }
    end
    PkNav.tapTitle(self, function() return not self.zen and self.title_bar end, "play") -- quick settings
    -- zen mode: a tap above or below the board leaves it (the board takes
    -- its own taps first)
    self.ges_events.PkZenTap = { GestureRange:new{
        ges = "tap",
        range = function() return self.zen and self.dimen or nil end,
    } }
    -- (the subtitle's discs follow at the next move or clock tick)
    PkSide.followNight(self, function(v) if v.raw_text then v:_setText(PkSide.swap(v.raw_text)) end end)
    self.has_engine = PkEngine.installed(self.engine_path)
    -- the board takes the whole width, as in puzzles: the moves in the
    -- panel; the move list beside the board on request (☰, remembered).
    -- Zen mode (☰, remembered, as on Lichess): the board alone, centred;
    -- above it the clocks of a timed game, below it how the game ended. A
    -- tap on either blank part (or Back) leaves it.
    self.list_pref = PkProgress.readSetting("play.movelist") == "1"
    self.zen = PkProgress.readSetting("play.zen") == "1"
    self.title_bar = TitleBar:new{
        fullscreen = true,
        title = _("Play"),
        subtitle = "",
        title_shrink_font_to_fit = true,
        with_bottom_line = true,
        left_icon = "appbar.menu",
        left_icon_tap_callback = function() self:showMenu() end,
        close_callback = function() self:onClose() end,
    }
    self.buttons = ButtonTable:new{
        width = self.dimen.w - 2 * Size.padding.default,
        buttons = {{
            { id = "new", text = _("New game"), callback = function() self:showSetup() end },
            { id = "takeback", text = _("Take back"), callback = function() self:takeBack() end },
            { id = "analyse", text = _("Analyse"), callback = function() self:analyse() end },
        }},
        zero_sep = true,
    }
    self:_layout()
    local saved, times = PkPlay.restore(PkProgress.readSetting("play.current"), { engine = self.has_engine })
    self.resumed = saved ~= nil
    self:startGame(saved or PkPlay.new(self:settings(), { engine = self.has_engine }), times)
end

--- The board as large as the screen allows, the panel three lines below
-- it; with a clock, a clock line above and below the board. In zen mode,
-- the whole screen with a line above and below (and a clock line). The
-- list follows the choice, never in zen mode.
function PkPlayView:_layout()
    self.list_shown = self.list_pref and not self.zen
    local pad = Size.padding.default
    -- a clock line: the height of its text
    local probe = TextWidget:new{ text = "0:00", face = self:_clockFace() }
    self.clock_h = probe:getSize().h + Screen:scaleBySize(4)
    probe:free()
    local clocks_h = self.timer and 2 * self.clock_h or 0
    if self.zen then
        local line_h = Screen:scaleBySize(36) -- the result
        self.board_size = math.min(self.dimen.w, self.dimen.h - 2 * line_h - clocks_h - 4 * pad)
        self.text_h = math.floor((self.dimen.h - self.board_size) / 2) - pad
        return
    end
    local free_h = self.dimen.h - self.title_bar:getHeight() - self.buttons:getSize().h - clocks_h
    -- with a clock, the clocks show the turn: two lines are enough
    local panel_min = Screen:scaleBySize(self.timer and 54 or 80)
    self.board_size = math.min(self.dimen.w, free_h - panel_min - 3 * pad)
    self.text_h = free_h - self.board_size - 3 * pad
end

--- The settings of the last new game (pkplay.lua).
function PkPlayView:settings()
    return PkPlay.loadSettings(PkProgress.readSetting)
end

---------------------------------------------------------------------------
-- A game

--- Shows `play` (a PkPlay game); `times`: the clocks' time left (resumed).
function PkPlayView:startGame(play, times)
    self:_stopClock()
    if self.engine and self.search then self.engine.send("stop") end
    self.search = nil
    self.play = play
    self.game = play.chess -- the board's game
    local base, inc = PkPlay.clockSpec(play.settings.clock)
    self.timer = nil
    if base then
        self.timer = Timer:new({ w = base, b = base }, { w = inc, b = inc }, function() self:_onClockTick() end)
        if times then self.timer.time = { w = times.w, b = times.b } end
        self.timer.currentPlayer = play:turn()
    end
    self.face_to_face = not play:vsEngine() and play.settings.face
    local flipped = play:vsEngine() and play.user_side == "b"
    self:_layout() -- (a clock takes two lines)
    self:_build(flipped)
    if play:vsEngine() then self:_prepareEngine(true) end
    self:refresh(true)
    self:_save()
    self:_next()
end

-- The screen for the board's orientation; the board shows the game (a new
-- board starts empty, a kept one has the last game's; the page refresh
-- that follows shows it).
function PkPlayView:_build(flipped)
    -- (_buildScreen keeps a board of another size: zen mode, a clock)
    if self.board and self._board_for ~= self.board_size then
        self.board:free()
        self.board = nil
    end
    self._board_for = self.board_size
    self:_buildScreen(flipped)
    if self.zen then self:_buildZen() end
    self:_addClocks()
    self.board.game = self.game
    self.board:updateBoard(true)
end

-- With a clock: a line above and below the board, each player's time on
-- their side, both at Black's right (as a clock beside a real board): the
-- left edge, the right one when the board is flipped. The running clock
-- in bold; face to face, the clock at the top upside down.
function PkPlayView:_addClocks()
    self.clock_rows = nil
    if not self.timer then return end
    local top = self.board.flipped and "w" or "b"
    local bottom = top == "w" and "b" or "w"
    local rows = { [top] = self:_clockRow(true), [bottom] = self:_clockRow(false) }
    self.clock_rows = rows
    -- the board's container: the one around the board in the layout
    for i, w in ipairs(self.vgroup) do
        if w[1] == self.board or (w[1] and w[1][1] == self.board) then
            table.insert(self.vgroup, i + 1, rows[bottom])
            table.insert(self.vgroup, i, rows[top])
            break
        end
    end
    self.vgroup:resetLayout()
    self:_updateClocks(true)
end

-- A clock line keeps where it was painted: its own refresh region.
local ClockRow = CenterContainer:extend{}
function ClockRow:paintTo(bb, x, y)
    self.dimen.x, self.dimen.y, self.painted = x, y, true
    CenterContainer.paintTo(self, bb, x, y)
end

-- The clocks' font: larger face to face, read from across the table.
function PkPlayView:_clockFace()
    return Font:getFace("cfont", self:_clockSize())
end

function PkPlayView:_clockSize()
    return self.face_to_face and 26 or 18
end

-- An empty clock line, as wide as the screen, its text at the board's edge:
-- at each player's right face to face (the top one at the screen's left),
-- else both at the right.
function PkPlayView:_clockRow(at_top)
    local left = self.face_to_face and at_top
    local Edge = left and LeftContainer or RightContainer
    return ClockRow:new{
        edge = left and "left" or "right", -- (tests)
        dimen = Geometry:new{ w = self.dimen.w, h = self.clock_h },
        Edge:new{
            -- (a margin from the board's edge, and from the screen's when the
            -- board fills the width)
            dimen = Geometry:new{
                w = math.min(self.board:getSize().w, self.dimen.w - 2 * Size.padding.large)
                    - 2 * Size.padding.large,
                h = self.clock_h,
            },
            TextWidget:new{ text = "", face = self:_clockFace() },
        },
    }
end

-- The turn beside the clock of the side to move: ▶ while its clock runs,
-- ⏸ before the clock starts (drawn, not a glyph: every font has them).
local TurnMark = Widget:extend{ kind = "run", size = 20 }
function TurnMark:getSize()
    return Geometry:new{ w = self.size, h = self.size }
end
function TurnMark:paintTo(bb, x, y)
    local s, c = self.size, Blitbuffer.COLOR_BLACK
    if self.kind == "pause" then
        local bar = math.max(2, math.floor(s / 3))
        bb:paintRect(x + math.floor(s / 12), y, bar, s, c)
        bb:paintRect(x + s - math.floor(s / 12) - bar, y, bar, s, c)
        return
    end
    for i = 0, s - 1 do -- a triangle pointing right
        local half = math.min(i, s - 1 - i)
        bb:paintRect(x, y + i, half + 1, 1, c)
    end
end

-- The turn mark of `color`'s clock: "run", "pause" or nil.
function PkPlayView:_turnMark(color)
    if self.play.result or self.play:turn() ~= color then return nil end
    return self.timer.running and "run" or "pause"
end

-- The widget for `color`'s time: the turn mark, bold when running, upside
-- down at the top face to face.
function PkPlayView:_clockWidget(color)
    local timer = self.timer
    local text = PkSide.mark(color) .. " " .. PkPlayView.clockText(timer:getRemainingTime(color))
    local drawn_bold = timer.running and timer.currentPlayer == color
    local tw = TextWidget:new{ text = text, face = self:_clockFace(), bold = drawn_bold }
    local th = tw:getSize().h
    local mark_size = math.floor(th * 0.45)
    local mark = self:_turnMark(color)
    local w = HorizontalGroup:new{
        align = "center",
        mark and TurnMark:new{ kind = mark, size = mark_size } or HorizontalSpan:new{ width = mark_size },
        HorizontalSpan:new{ width = math.floor(mark_size / 2) },
        tw,
    }
    local top = self.board.flipped and "w" or "b"
    if not (self.face_to_face and color == top) then return w, text, drawn_bold, mark end
    tw = w
    local size = tw:getSize()
    local bb = Blitbuffer.new(size.w, size.h, Blitbuffer.TYPE_BB8)
    bb:fill(Blitbuffer.COLOR_WHITE)
    tw:paintTo(bb, 0, 0)
    tw:free()
    return ImageWidget:new{ image = bb, image_disposable = true, rotation_angle = 180 }, text, drawn_bold, mark
end

--- Shows the clocks' times (`all`: both, else those that changed), each
-- line refreshed on its own.
function PkPlayView:_updateClocks(all)
    local rows, timer = self.clock_rows, self.timer
    if not (rows and timer) then return end
    for color, row in pairs(rows) do
        local bold = timer.running and timer.currentPlayer == color
        local key = PkPlayView.clockText(timer:getRemainingTime(color)) .. (bold and "*" or "") .. PkSide.mark(color)
            .. (self:_turnMark(color) or "")
        if all or row.key ~= key then
            local widget, text, drawn_bold, mark = self:_clockWidget(color)
            local edge = row[1]
            if edge[1] then edge[1]:free() end
            edge[1] = widget
            row.key, row.text, row.bold, row.size, row.mark = key, text, drawn_bold, self:_clockSize(), mark
            if not all and row.painted then
                UIManager:setDirty(self, PkRefresh.STEP, row.dimen)
            end
        end
    end
end

-- Zen mode: the board of _buildScreen, centred, between the clock line and
-- the panel (the result), without title bar or buttons.
function PkPlayView:_buildZen()
    local pad = Size.padding.default
    local clock_h = self.timer and self.clock_h or 0
    local band_h = math.floor((self.dimen.h - self.board:getSize().h) / 2) - clock_h
    self.vgroup = VerticalGroup:new{
        align = "center",
        VerticalSpan:new{ width = band_h },
        CenterContainer:new{
            dimen = Geometry:new{ w = self.dimen.w, h = self.board:getSize().h },
            self.board,
        },
        self.text,
    }
    self.text_h = self.dimen.h - band_h - self.board:getSize().h - 2 * clock_h - pad
    self[1] = FrameContainer:new{
        background = Blitbuffer.COLOR_WHITE,
        bordersize = 0,
        padding = 0,
        width = self.dimen.w,
        height = self.dimen.h,
        self.vgroup,
    }
end

-- Zen mode: a short rounded bar near the top and bottom edges (as a
-- phone's home indicator) shows where a tap leaves it.
function PkPlayView:paintTo(bb, x, y)
    InputContainer.paintTo(self, bb, x, y)
    if not self.zen then return end
    local w, h, r = Screen:scaleBySize(90), Screen:scaleBySize(5), Screen:scaleBySize(2)
    local margin = Screen:scaleBySize(10)
    local bx = x + math.floor((self.dimen.w - w) / 2)
    bb:paintRoundedRect(bx, y + margin, w, h, Blitbuffer.COLOR_DARK_GRAY, r)
    bb:paintRoundedRect(bx, y + self.dimen.h - margin - h, w, h, Blitbuffer.COLOR_DARK_GRAY, r)
end

function PkPlayView:onPkZenTap(_arg, ges)
    if not self.zen then return false end
    local b = self.board and self.board.dimen
    if b and ges.pos and ges.pos.y >= b.y and ges.pos.y < b.y + b.h then return false end
    self:toggleZen()
    return true
end

--- The new game dialog; Start begins the game (settings remembered).
function PkPlayView:showSetup()
    self.setup = PkPlaySetup.show{
        settings = self:settings(),
        has_engine = self.has_engine,
        on_start = function(settings)
            self.setup = nil
            PkPlay.saveSettings(settings, PkProgress.writeSetting)
            if self.engine then self.engine.send("ucinewgame") end
            self:startGame(PkPlay.new(settings, { engine = self.has_engine }))
        end,
    }
    return self.setup
end

-- A move by the board (the user, or either player), already in the game:
-- taken back if it was not theirs to play (the board was not locked in time).
function PkPlayView:onBoardMove(move)
    local play = self.play
    if play.result or move.color == play.engine_side then
        self:_takeBackMove()
        return self:refresh()
    end
    self.play:played()
    self:_afterMove()
end

function PkPlayView:_afterMove()
    if self.timer then
        if self.play.result then
            self.timer:stop(true)
        elseif self.timer.running then
            self.timer:switchPlayer()
        else
            -- the first move since the start (or a pause): the next player's clock runs
            self.timer.currentPlayer = self.play:turn()
            self.timer:start()
        end
    end
    self:refresh()
    self:_save()
    self:_next()
end

-- Stockfish moves when it is its turn.
function PkPlayView:_next()
    if self.play:isEngineTurn() then self:_think() end
end

function PkPlayView:takeBack()
    if not self.play:canTakeBack() then return end
    if self.engine and self.search then self.engine.send("stop") end
    self.search = nil
    self:_stopClock()
    self.play:takeBack()
    if self.timer then self.timer.currentPlayer = self.play:turn() end
    self.board:updateBoard()
    self:refresh()
    self:_save()
end

function PkPlayView:resign()
    local play = self.play
    if play.result then return end
    play:resign(play:vsEngine() and play.user_side or play:turn())
    self:_gameOver()
end

function PkPlayView:_gameOver()
    if self.engine and self.search then self.engine.send("stop") end
    self.search = nil
    self:_stopClock()
    self:refresh()
    self:_save()
end

--- Opens the analysis board with the game, at move `ply` (default: the last).
function PkPlayView:analyse(ply)
    local moves = self.game.history({ verbose = true })
    return require("pkanalysis").show{
        fen = self.play.start_fen,
        moves = moves,
        pos = ply or #moves,
        flipped = self.board and self.board.flipped,
    }
end

-- A tap on a move of the list: that position on the analysis board.
function PkPlayView:onListSelect(ply)
    self:analyse(ply)
end

-- Saves the game in progress (none once over, or before a move: the new
-- game dialog comes next).
function PkPlayView:_save()
    local play = self.play
    if play.result or #self.game.history() == 0 then
        PkProgress.writeSetting("play.current", nil)
        return
    end
    local times = self.timer and {
        w = self.timer:getRemainingTime("w"),
        b = self.timer:getRemainingTime("b"),
    } or nil
    PkProgress.writeSetting("play.current", play:serialize(times))
end

---------------------------------------------------------------------------
-- Clocks

local function clockText(seconds)
    seconds = math.max(0, math.floor(seconds))
    local h, m, s = math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60
    if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%d:%02d", m, s)
end
PkPlayView.clockText = clockText

function PkPlayView:_stopClock()
    if self.timer then self.timer:stop() end
end

function PkPlayView:_onClockTick()
    local timer, play = self.timer, self.play
    if not timer then return end
    local player = timer.currentPlayer
    if timer:getRemainingTime(player) <= 0 and not play.result then
        play:flag(player)
        self:_gameOver()
        return
    end
    self:_updateClocks()
end

---------------------------------------------------------------------------
-- Display

-- "You (○ White) · Stockfish 1500", "Two players, face to face" (the
-- clocks are beside the board).
function PkPlayView:_subtitle()
    local play = self.play
    if play:vsEngine() then
        local engine = T(_("Stockfish %1"), PkPlay.levelName(play.settings.level))
        return T(_("You (%1) · %2"), PkSide.name(play.user_side), engine)
    end
    return play.settings.face and _("Two players, face to face") or _("Two players")
end

function PkPlayView:_setSubtitle()
    if not self.zen then PkRefresh.setSubTitle(self, self:_subtitle()) end
    self:_updateClocks()
end

local LINE_PLIES = 12 -- the last moves in the panel

-- "… 11. Nf3 Nc6 12. Bb5": the last moves in the panel when the move list
-- is hidden.
function PkPlayView:_lineText()
    local sans = self.game.history()
    if #sans == 0 then return nil end
    local fields = {}
    for f in self.play.start_fen:gmatch("%S+") do fields[#fields + 1] = f end
    local number, white = tonumber(fields[6]) or 1, fields[2] ~= "b"
    local first = math.max(1, #sans - LINE_PLIES + 1)
    local parts = first > 1 and { "…" } or {}
    for i, san in ipairs(sans) do
        if i >= first then
            if white then
                parts[#parts + 1] = number .. ". " .. san
            elseif i == first then
                parts[#parts + 1] = number .. "… " .. san
            else
                parts[#parts + 1] = san
            end
        end
        if not white then number = number + 1 end
        white = not white
    end
    return table.concat(parts, " ")
end

--- Redraws board, panel, list and buttons from the game (`page`: the
-- whole screen, e.g. a new game).
function PkPlayView:refresh(page)
    local play, board = self.play, self.board
    local history = self.game.history({ verbose = true })
    local last = history[#history]
    board:setHighlights(last and { last.from, last.to } or {})
    board:setLocked(not play:isUserTurn())
    local lines = {}
    local result = play:resultText()
    if self.zen then
        lines[1] = result
    elseif result then
        lines[#lines + 1] = result
    elseif play:isEngineTurn() then
        lines[#lines + 1] = _("Stockfish is thinking…")
    elseif self.timer then -- luacheck: ignore 542
        -- (nothing: the clocks show the turn, the moves a check)
    elseif play:vsEngine() then
        lines[#lines + 1] = self.game.in_check() and _("Check. Your move.") or _("Your move.")
    else
        lines[#lines + 1] = T(self.game.in_check() and _("Check. %1 to move.") or _("%1 to move."),
            PkSide.name(play:turn()))
    end
    local fens = { play.start_fen }
    do
        local probe = require("pkchess"):new()
        probe.load(play.start_fen)
        for _, m in ipairs(history) do
            probe.move({ from = m.from, to = m.to, promotion = m.promotion })
            fens[#fens + 1] = probe.fen()
        end
    end
    -- the last moves (unless the list shows them), then the opening
    if not self.movelist and not self.zen then
        local line = self:_lineText()
        if line then lines[#lines + 1] = line end
    end
    local opening = not self.zen and PkOpeningNames.latest(fens)
    if opening then lines[#lines + 1] = opening end
    self:_setText(table.concat(lines, "\n"))
    local sans = {}
    for i, m in ipairs(history) do sans[i] = m.san end
    local fields = {}
    for f in play.start_fen:gmatch("%S+") do fields[#fields + 1] = f end
    self:_setListMoves(sans, #sans, tonumber(fields[6]) or 1, fields[2] == "b")
    self.buttons:getButtonById("takeback"):enableDisable(play:canTakeBack())
    self.buttons:getButtonById("analyse"):enableDisable(#history > 0)
    self:_setSubtitle()
    self:_redraw(page)
end

---------------------------------------------------------------------------
-- Stockfish

function PkPlayView:_enginePath()
    return self.engine_path or PkEngine.PATH
end

-- Starts Stockfish the first time; sets its strength (`new_game`: for the
-- game starting).
function PkPlayView:_prepareEngine(new_game)
    if not self.engine then
        local engine = require("pkuci").UCIEngine.spawn(self:_enginePath(), { self:_enginePath() })
        if not engine then
            logger.warn("Paperknight: cannot start the engine", self:_enginePath())
            return self:_engineGone()
        end
        self.engine = engine
        engine:on("uciok", function()
            logger.info("Paperknight: engine ready, memory:", require("pkutils").memoryLine(engine.pid, "engine"))
            self.engine_ready = true
            self:_setStrength()
            self:_next()
        end)
        engine:on("bestmove", function(move) self:_onBestmove(move) end)
        engine:on("eof", function()
            logger.warn("Paperknight: the engine exited")
            self:_engineGone()
        end)
        engine:uci()
    elseif new_game and self.engine_ready then
        self:_setStrength()
    end
end

function PkPlayView:_setStrength()
    local level = self.play.settings.level
    if level == 0 then
        self.engine:setOption("UCI_LimitStrength", "false")
    else
        self.engine:setOption("UCI_LimitStrength", "true")
        self.engine:setOption("UCI_Elo", tostring(level))
    end
end

function PkPlayView:_think()
    if not (self.engine and self.engine_ready) or self.search then return end
    local moves = self.play:uciMoves()
    self.search = { moves = moves }
    local left = self.timer and self.timer:getRemainingTime(self.play.engine_side) or nil
    self.engine:position{ fen = self.play.start_fen, moves = moves }
    self.engine:go{ movetime = self.play:movetime(left) }
end

function PkPlayView:_onBestmove(uci)
    local search = self.search
    self.search = nil
    local play = self.play
    -- a search for another position (a take-back, a new game): ignored
    if not search or search.moves ~= play:uciMoves() or not play:isEngineTurn() then
        return self:_next()
    end
    local move = play:play({ from = uci:sub(1, 2), to = uci:sub(3, 4),
                             promotion = #uci > 4 and uci:sub(5, 5) or nil }, true)
    if not move then
        logger.warn("Paperknight: illegal engine move", uci, "in", self.game.fen())
        UIManager:show(InfoMessage:new{
            text = T(_("Stockfish played an illegal move (%1). Take back, or start a new game."), tostring(uci)),
        })
        return
    end
    self.board:showMove(move)
    self:_afterMove()
end

-- Stockfish stopped or could not start: the game goes on between two players.
function PkPlayView:_engineGone()
    if self.engine then self.engine:stop() end
    self.engine, self.engine_ready, self.search = nil, false, nil
    local play = self.play
    if play:vsEngine() then
        play.engine_side, play.user_side, play.settings.opponent = nil, nil, "human"
        play.chess.set_human("w", true)
        play.chess.set_human("b", true)
        UIManager:show(InfoMessage:new{ text = _("Stockfish stopped: the game goes on between two players.") })
        self:refresh()
    end
end

---------------------------------------------------------------------------
-- Menu, saving, closing

function PkPlayView:showMenu()
    local play = self.play
    local dialog
    local function close() UIManager:close(dialog); self.menu_dialog = nil end
    local resign_text = play:vsEngine() and _("Resign")
        or T(_("Resign (%1)"), PkSide.name(play:turn()))
    local buttons = {
        {
            { text = resign_text, enabled = play.result == nil and #self.game.history() > 0, callback = function()
                close()
                UIManager:show(ConfirmBox:new{
                    text = _("Resign this game?"),
                    ok_text = _("Resign"),
                    ok_callback = function() self:resign() end,
                })
            end },
            { text = _("Flip board"), callback = function() close(); self:flip() end },
        },
        {
            { text = self.list_pref and _("Hide move list") or _("Show move list"),
              callback = function() close(); self:toggleList() end },
            { text = _("Save game as a study…"), enabled = #self.game.history() > 0,
              callback = function() close(); self:askSave() end },
        },
        {
            { text = _("Zen mode"),
              callback = function() close(); self:toggleZen() end },
        },
    }
    buttons[#buttons + 1] = PkNav.moreRow(close, "play")
    dialog = ButtonDialog:new{ buttons = buttons }
    self.menu_dialog = dialog
    UIManager:show(dialog)
end

function PkPlayView:flip()
    self:_build(not self.board.flipped)
    self:refresh(true)
end

function PkPlayView:toggleList()
    self.list_pref = not self.list_pref
    PkProgress.writeSetting("play.movelist", self.list_pref and "1" or "0")
    self:_layout()
    self:_build(self.board.flipped)
    self:refresh(true)
end

--- Zen mode on or off (remembered): the board may grow, so it is rebuilt.
function PkPlayView:toggleZen()
    self.zen = not self.zen
    PkProgress.writeSetting("play.zen", self.zen and "1" or "0")
    self:_layout()
    self:_build(self.board.flipped)
    self:refresh(true)
end

--- Writes the game to <studies>/Games/<name>.pgn; returns the path, or nil
-- and an error.
function PkPlayView:saveGame(name, dir)
    return require("pkanalysis").writePgn(self.play:pgn(name), name,
        dir or (require("pkstudies").dir() .. "/Games"))
end

function PkPlayView:askSave()
    local dialog
    dialog = InputDialog:new{
        title = _("Save game as a study"),
        input = os.date("Game %Y-%m-%d %H.%M"),
        buttons = {{
            { text = _("Cancel"), id = "close", callback = function() UIManager:close(dialog) end },
            { text = _("Save"), is_enter_default = true, callback = function()
                local name = dialog:getInputText()
                UIManager:close(dialog)
                local path, err = self:saveGame(name)
                if path then
                    UIManager:show(InfoMessage:new{
                        text = T(_("Saved in Studies → Games:\n%1"), path:match("([^/]+)$")),
                        timeout = 3,
                    })
                else
                    logger.warn("Paperknight: cannot save the game:", err)
                    UIManager:show(InfoMessage:new{ text = T(_("Cannot save the game: %1"), tostring(err)) })
                end
            end },
        }},
    }
    self.save_dialog = dialog -- tests
    UIManager:show(dialog)
    dialog:onShowKeyboard()
end

function PkPlayView:onClose()
    if self.zen then -- Back: out of zen mode first
        self:toggleZen()
        return true
    end
    PkRefresh.close(self)
    return true
end

-- However the screen closes (X, Back, PkNav): the game saved with its
-- clocks, the clock and Stockfish stopped.
function PkPlayView:onCloseWidget()
    self:_stopClock()
    if self.play then self:_save() end
    if self.engine then
        self.engine:stop()
        self.engine = nil
    end
    if self.board then self.board:free() end
    if self.text then self.text:free() end
end

return PkPlayView
