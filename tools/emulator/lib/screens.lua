-- Layout checks at a given screen size, shared by the screens-*.lua
-- scenarios (each names its size in its first line, `-- screen: W H DPI`,
-- read by run.sh). Every mode opens; its board is whole on the screen,
-- with square squares, as large as the layout allows; the move list and
-- the buttons are on the screen and clear of the board; a move tapped on
-- the board is played, and its refresh covers its two squares.
local UIManager = require("ui/uimanager")

return function(h)
    local Screen = require("device").screen
    local W, H = Screen:getWidth(), Screen:getHeight()
    local size = ("%dx%d@%d"):format(W, H, Screen:getDPI())
    -- the size the scenario names in its first line
    local f = assert(io.open(os.getenv("PK_SCENARIO")))
    local want_w, want_h, want_dpi = f:read("*l"):match("^%-%- screen: (%d+) (%d+) (%d+)")
    f:close()
    h.check(W == tonumber(want_w) and H == tonumber(want_h) and Screen:getDPI() == tonumber(want_dpi),
        ("the screen the scenario names, %sx%s@%s: %s"):format(want_w, want_h, want_dpi, size))
    local function top() return UIManager._window_stack[#UIManager._window_stack].widget end
    local function menuItem(menu, text)
        for _, w in ipairs(menu.item_group) do
            if w.text and w.text:find(text, 1, true) then return w end
        end
    end
    local function rect(d) return ("%d,%d %dx%d"):format(d.x, d.y, d.w, d.h) end
    local function onScreen(d) return d.x >= 0 and d.y >= 0 and d.x + d.w <= W and d.y + d.h <= H end
    local function overlap(a, b)
        return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
    end
    local function square(view, sq) return view.board.table:getButtonById(view.board.chessToId(sq)) end

    local function layout(name, view)
        h.settle()
        local bd = view.board.dimen
        h.check(bd and onScreen(bd), name .. ": the board on the screen: " .. (bd and rect(bd) or "no place"))
        local a1, h8 = square(view, "a1").dimen, square(view, "h8").dimen
        for _, d in ipairs({ a1, h8 }) do
            h.check(math.abs(d.w - d.h) <= 1, name .. ": square squares: " .. rect(d))
            h.check(d.x >= bd.x and d.y >= bd.y and d.x + d.w <= bd.x + bd.w and d.y + d.h <= bd.y + bd.h,
                name .. ": squares inside the board: " .. rect(d) .. " in " .. rect(bd))
        end
        local side = math.max(math.abs(h8.x - a1.x), math.abs(h8.y - a1.y)) + a1.w
        h.check(side >= 0.6 * W, ("%s: a large board, %d of %d px"):format(name, side, W))
        local bt = view.buttons and view.buttons.dimen
        h.check(bt and onScreen(bt), name .. ": the buttons on the screen: " .. (bt and rect(bt) or "no place"))
        h.check(bt.y >= bd.y + bd.h, name .. ": the buttons below the board: " .. rect(bt) .. ", board " .. rect(bd))
        local ml = view.movelist and view.movelist.dimen
        if ml then
            h.check(onScreen(ml), name .. ": the move list on the screen: " .. rect(ml))
            h.check(not overlap(ml, bd) and not overlap(ml, bt), name .. ": the move list clear of the board and buttons: " .. rect(ml))
        end
        h.shot("screens-" .. size .. "-" .. name)
    end

    -- Puzzles
    local pk = h.ui.paperknight
    local view = pk:startPuzzles()
    h.check(view, "puzzles opened")
    layout("puzzles", view)
    view:onClose(); h.settle()

    -- A study chapter (the move list beside the board)
    local list = require("pkstudies").show()
    h.settle()
    h.tapWidget(menuItem(list, "study")); h.settle()
    h.tapWidget(menuItem(top(), "1. Italian ideas")); h.settle()
    view = top()
    h.check(view.name == "paperknight_study", "study opened")
    layout("study", view)
    view:onClose(); h.settle()
    UIManager:close(top()); UIManager:close(top()); h.settle()

    -- Openings: the drill
    list = require("pkopenings").show()
    h.settle()
    h.tapWidget(menuItem(list, "repertoire")); h.settle()
    view = top()
    h.check(view.name == "paperknight_drill", "drill opened")
    layout("openings", view)
    view:onClose(); h.settle()
    UIManager:close(top()); h.settle()

    -- Master games
    local PkGames = require("pkgames")
    PkGames.path = os.getenv("PAPERKNIGHT_STUDIES_DIR") .. "/games.tsv"
    PkGames.reset()
    local PkNav = require("pknav")
    PkNav.open("games"); h.settle()
    h.tapWidget(menuItem(top(), "The Opera Game")); h.settle()
    view = top()
    h.check(view.name == "paperknight_master_game", "game opened")
    layout("games", view)
    view:onClose(); h.settle()
    UIManager:close(top()); h.settle()

    -- Play (two players: no engine here)
    view = pk:startGame()
    h.settle()
    h.tapWidget(h.findButton(view.setup, "Start")); h.settle()
    layout("play", view)
    -- zen mode: the board alone, whole and square, wider than with the
    -- buttons; a tap above it leaves zen mode
    local before = view.board_size
    view:toggleZen(); h.settle()
    h.check(view.zen and (view.panel_text or "") == "", "play: zen mode, nothing under the board")
    local bd = view.board.dimen
    h.check(onScreen(bd) and bd.y > 0 and bd.y + bd.h < H, "play-zen: the board on the screen: " .. rect(bd))
    local a1 = square(view, "a1").dimen
    h.check(math.abs(a1.w - a1.h) <= 1, "play-zen: square squares: " .. rect(a1))
    h.check(view.board_size >= before, ("play-zen: the board as large or larger, %d then %d"):format(before, view.board_size))
    h.shot("screens-" .. size .. "-play-zen")
    h.tap(math.floor(W / 2), 5)
    h.check(not view.zen, "play-zen: a tap above the board leaves it")
    view:onClose(); h.settle()

    -- The analysis board, with its move list; a move tapped on the board
    view = PkNav.open("analysis")
    h.check(view and view.name == "paperknight_analysis", "analysis board opened")
    layout("analysis", view)
    local e2, e4 = square(view, "e2").dimen, square(view, "e4").dimen
    local stop = h.recordRefreshes()
    h.tapWidget(square(view, "e2")); h.tapWidget(square(view, "e4"))
    local sent = stop()
    h.check(view.pos == 1 and view.movelist.moves[1] == "e4", "e2-e4 tapped and played")
    local covered
    for _, r in ipairs(sent) do
        h.check(r.w * r.h < W * H, ("not a whole-screen refresh: %s %dx%d"):format(r.mode, r.w, r.h))
        if r.x <= math.min(e2.x, e4.x) and r.y <= math.min(e2.y, e4.y)
                and r.x + r.w >= math.max(e2.x + e2.w, e4.x + e4.w) and r.y + r.h >= math.max(e2.y + e2.h, e4.y + e4.h) then
            covered = true
        end
    end
    h.check(covered, "a refresh covers e2 and e4 (" .. #sent .. " refreshes)")
    view:onClose(); h.settle()
end
