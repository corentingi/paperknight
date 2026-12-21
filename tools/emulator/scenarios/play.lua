-- Play (pkplayview.lua, ADR-0020): the new game dialog, a game against a
-- fake Stockfish (scripted replies; it logs what it is sent), take-back,
-- resuming, resigning, two players face to face (Black's pieces upside
-- down) with a clock, checkmate, the flag, saving, the analysis board.
-- Squares are tapped like a user would.
local UIManager = require("ui/uimanager")

return function(h)
    local pk = h.ui.paperknight
    local PkProgress = require("pkprogress")
    local home = os.getenv("HOME")
    local function top() return UIManager._window_stack[#UIManager._window_stack].widget end
    local function read(path)
        local f = io.open(path)
        if not f then return "" end
        local s = f:read("*a")
        f:close()
        return s
    end

    -- the fake engine: a reply per position (the moves after "moves")
    local log = home .. "/engine.log"
    local script = home .. "/fake-stockfish.sh"
    local f = assert(io.open(script, "w"))
    f:write('#!/bin/sh\nmoves=\nwhile read l; do echo "$l" >> "' .. log .. '"; case "$l" in\n'
        .. '  uci) echo "id name FakeFish"; echo uciok;;\n'
        .. '  isready) echo readyok;;\n'
        .. '  position*) moves="${l#*moves }"; [ "$moves" = "$l" ] && moves=;;\n'
        .. '  go*) case "$moves" in\n'
        .. '      "") echo "bestmove e2e4";;\n'
        .. '      "e2e4 e7e5") echo "bestmove g1f3";;\n'
        .. '      "e2e4 c7c5") echo "bestmove g1f3";;\n'
        .. '      *) echo "bestmove 0000";;\n'
        .. '    esac;;\n'
        .. '  quit) exit 0;;\nesac; done\n')
    f:close()
    os.execute("chmod +x '" .. script .. "'")

    local view
    local function sq(square) return view.board.table:getButtonById(view.board.chessToId(square)) end
    local function move(from, to) h.tapWidget(sq(from)); h.tapWidget(sq(to)) end
    local function history() return table.concat(view.game.history(), " ") end
    local function panel() return view.panel_text or "" end
    local function radio(setup, key, text)
        local found
        for _, row in ipairs(setup.radios[key].radio_buttons_layout) do
            for _, b in ipairs(row) do if b.text == text then found = b end end
        end
        return found
    end

    -- 1. Against Stockfish, as Black: it opens by itself. (A dialog closed
    -- without a game: it comes back next time.)
    view = pk:startGame{ engine_path = script }
    h.settle()
    view.setup:onClose()
    view:onClose()
    h.settle()
    view = pk:startGame{ engine_path = script }
    h.settle()
    local setup = view.setup
    h.check(setup and setup.has_engine and setup.choice.opponent == "engine", "dialog: Stockfish by default")
    h.tapWidget(radio(setup, "side", "Black"))
    h.tapWidget(radio(setup, "level", "1800"))
    h.check(setup.choice.side == "b" and setup.choice.level == 1800, "side and strength chosen")
    h.shot("play-setup")
    h.tapWidget(h.findButton(setup, "Start"))
    h.settle()
    h.check(view.board.flipped, "Black: the board from Black's side")
    local Screen = require("device").screen
    -- (as large as in puzzles: the height limits it a little)
    h.check(not view.movelist and view.board_size >= 0.9 * Screen:getWidth(), "the board nearly as wide as the screen: "
        .. view.board_size .. " of " .. Screen:getWidth())
    h.check(h.waitFor(function() return history() == "e4" end, 5), "Stockfish opened: " .. history())
    local sent = read(log)
    h.check(sent:find("setoption name UCI_LimitStrength value true", 1, true)
        and sent:find("setoption name UCI_Elo value 1800", 1, true), "strength set: " .. sent)
    h.check(sent:find("go movetime 1000", 1, true), "thinking time of the level")
    h.check(view.title_bar.subtitle_widget.text:find("Stockfish 1800", 1, true), "subtitle: "
        .. view.title_bar.subtitle_widget.text)
    h.check(panel():find("Your move.", 1, true), "your move: " .. panel())
    h.check(not view.buttons:getButtonById("takeback").enabled, "nothing of yours to take back")
    move("e7", "e5")
    h.check(h.waitFor(function() return history() == "e4 e5 Nf3" end, 5), "Stockfish replied: " .. history())
    h.check(panel():find("1. e4 e5 2. Nf3", 1, true), "the moves in the panel: " .. panel())
    h.check(panel():find("King's Knight Opening", 1, true), "the opening named: " .. panel())
    h.shot("play-engine")

    -- 2. Take back: your move and its reply.
    h.tapWidget(view.buttons:getButtonById("takeback"))
    h.check(history() == "e4" and view.play:isUserTurn(), "taken back to your move: " .. history())

    -- 3. Closed and opened again: the game comes back, without the dialog.
    move("c7", "c5")
    h.check(h.waitFor(function() return history() == "e4 c5 Nf3" end, 5), "played on: " .. history())
    view:onClose()
    h.settle()
    view = pk:startGame{ engine_path = script }
    h.settle()
    h.check(view.resumed and not view.setup and history() == "e4 c5 Nf3", "resumed: " .. history())
    h.check(view.play.user_side == "b" and view.board.flipped, "as Black again")

    -- 4. Resigning ends it: the next opening asks for a new game.
    view:resign()
    h.settle()
    h.check(panel():find("Stockfish wins by resignation.", 1, true), "resigned: " .. panel())
    h.check(PkProgress.readSetting("play.current") == nil, "a finished game is not kept")
    h.check(view.board.locked, "the board takes no more moves")

    -- 5. Two players face to face, with a clock: Black's pieces upside down.
    setup = view:showSetup()
    h.settle()
    h.tapWidget(radio(setup, "opponent", "Two players"))
    h.settle() -- (the dialog rebuilds with the questions for two players)
    h.check(radio(setup, "face", "Face to face") and radio(setup, "face", "Face to face").checked, "face to face by default")
    h.tapWidget(radio(setup, "clock", "5 min"))
    h.tapWidget(h.findButton(setup, "Start"))
    h.settle()
    h.check(not view.board.flipped and view.board.face_to_face, "White's side, face to face")
    h.check(sq("e8").icon_rotation_angle == 180 and (sq("e1").icon_rotation_angle or 0) == 0,
        "the black king upside down, the white one upright")
    -- the clocks beside the board, Black's above, White's below; face to
    -- face each at its player's right (the top one at the screen's left)
    -- and the top one upside down
    local function clock(c) return view.clock_rows and view.clock_rows[c] end
    local function upside(c) return (clock(c)[1][1].rotation_angle or 0) == 180 end
    local bd = view.board.dimen
    h.check(clock("w") and clock("w").text:find("5:00", 1, true) and clock("b").text:find("5:00", 1, true),
        "the clocks: " .. (clock("w") and clock("w").text or "none"))
    h.check(clock("b").dimen.y < bd.y and clock("w").dimen.y >= bd.y + bd.h, ("Black's clock above the board, White's below: b %s w %s board %s+%s"):format(tostring(clock("b").dimen.y), tostring(clock("w").dimen.y), bd.y, bd.h))
    h.check(clock("b").edge == "left" and clock("w").edge == "right", "each clock at its player's right")
    h.check(upside("b") and not upside("w"), "face to face: Black's clock upside down")
    h.check(clock("w").size == 26 and clock("b").size == 26, "face to face: larger clocks")
    h.check(clock("w")[1].dimen.w <= bd.w - 2 * require("ui/size").padding.large,
        "the clocks a margin from the board's edge")
    h.check(not view.title_bar.subtitle_widget.text:find("5:00", 1, true), "no times in the subtitle: "
        .. view.title_bar.subtitle_widget.text)
    view:flip()
    h.settle()
    h.check(sq("e1").icon_rotation_angle == 180 and (sq("e8").icon_rotation_angle or 0) == 0,
        "flipped: the white king upside down, the black one upright")
    bd = view.board.dimen
    -- flipped: White across the Kindle now, their pieces and clock turned
    h.check(clock("w").dimen.y < bd.y and clock("w").edge == "left" and clock("b").edge == "right"
        and upside("w") and not upside("b"), "flipped: White's clock above, upside down, at White's right")
    view:flip()
    h.settle()
    h.check(sq("e8").icon_rotation_angle == 180, "flipped back")
    -- the clocks show the turn: no turn line in the panel, a pause mark
    -- beside White's clock until it starts, then a run mark
    h.check(not panel():find("to move", 1, true) and not panel():find("clock", 1, true),
        "no turn or clock line in the panel: " .. panel())
    h.check(clock("w").mark == "pause" and clock("b").mark == nil, "a pause mark beside White's clock")
    h.shot("play-face-to-face")
    move("f2", "f3")
    h.check(view.timer.running and view.timer.currentPlayer == "b", "Black's clock runs")
    h.check(clock("b").bold and not clock("w").bold, "the running clock in bold")
    h.check(clock("b").mark == "run" and clock("w").mark == nil, "the run mark beside Black's clock")
    h.check(sq("f3").icon_rotation_angle == 0 or sq("f3").icon_rotation_angle == nil, "a moved white pawn upright")
    move("e7", "e5")
    h.check(sq("e5").icon_rotation_angle == 180, "a moved black pawn stays upside down")
    move("g2", "g4"); move("d8", "h4")
    h.check(panel():find("Black wins by checkmate.", 1, true), "mate: " .. panel())
    h.check(not view.timer.running and view.board.locked, "clock stopped, board locked")
    h.check(view.board.mate_square == "e1", "# on the mated king")

    -- 6. Saved as a study, and on the analysis board.
    local dir = home .. "/games"
    local path = view:saveGame("Fool's mate", dir)
    h.check(path and read(path):find("1. f3 e5 2. g4 Qh4# 0-1", 1, true), "saved: " .. read(path or ""))
    h.tapWidget(view.buttons:getButtonById("analyse"))
    h.settle()
    local av = top()
    h.check(av.name == "paperknight_analysis" and av.pos == 4 and #av.line == 4, "the game on the analysis board")
    av:onClose()
    h.settle()

    -- 7. A take-back after the end: the game goes on; then the flag falls.
    h.tapWidget(view.buttons:getButtonById("takeback"))
    h.check(history() == "f3 e5 g4" and view.play.result == nil, "the mate taken back: " .. history())
    move("d8", "h4")
    h.check(view.play.result, "mated again")
    h.tapWidget(view.buttons:getButtonById("takeback"))
    move("a7", "a6") -- Black's move: White's clock runs
    view.timer:stop()
    view.timer.time.w = 0 -- (White's time is up: the next tick sees it)
    view.timer:start()
    h.check(h.waitFor(function() return view.play.result ~= nil end, 8), "flag fell")
    h.check(panel():find("Black wins on time.", 1, true), "on time: " .. panel())

    -- 8. Zen mode (☰, as on Lichess): the board alone, the clocks above it,
    -- how the game ended below it; a tap on a blank part (or Back) leaves
    -- it. Remembered.
    local size = view.board_size
    local Screen = require("device").screen
    local W, H = Screen:getWidth(), Screen:getHeight()
    local function shown(w)
        for _, x in ipairs(view.vgroup) do if x == w then return true end end
        return false
    end
    local function zenOn()
        view:showMenu(); h.settle()
        h.tapWidget(h.findButton(view.menu_dialog, "Zen mode")); h.settle()
    end
    zenOn()
    h.check(view.zen and PkProgress.readSetting("play.zen") == "1", "zen mode on, remembered")
    h.check(not shown(view.title_bar) and not shown(view.buttons) and not view.movelist,
        "zen: no title bar, buttons or move list")
    h.check(panel() == "Black wins on time.", "zen: below the board, only the result: " .. panel())
    local bd = view.board.dimen
    h.check(view.board_size > size and bd.y > 0 and bd.y + bd.h < H,
        ("zen: a larger board, %d then %d, between two blank parts"):format(size, view.board_size))
    view:startGame(require("pkplay").new(view:settings(), { engine = view.has_engine }))
    h.settle()
    h.check(panel() == "", "zen: nothing under the board during a game: " .. panel())
    h.check(view.clock_rows and view.clock_rows.b.text:find("5:00", 1, true)
        and view.clock_rows.b.dimen.y < view.board.dimen.y, "zen: the clocks beside the board")
    move("e2", "e4")
    h.check(history() == "e4" and panel() == "", "zen: a move on the board, still nothing: " .. panel())
    h.shot("play-zen")
    -- Back leaves zen mode, the game stays open
    view:onClose(); h.settle()
    h.check(not view.zen and top() == view and shown(view.title_bar), "Back: out of zen mode, Play still open")
    -- closed in zen mode and reopened: still zen; a tap above the board leaves it
    zenOn()
    require("pkrefresh").close(view); h.settle()
    view = pk:startGame{ engine_path = script }
    h.settle()
    h.check(view.zen and history() == "e4" and panel() == "", "reopened: still in zen mode: " .. panel())
    h.tap(math.floor(W / 2), 5)
    h.check(not view.zen and PkProgress.readSetting("play.zen") == "0", "a tap above the board: zen mode off")
    h.check(panel():find("1. e4", 1, true) and view.board_size == size and shown(view.buttons),
        "the moves, the buttons and the board as before: " .. panel())
    zenOn()
    h.tap(math.floor(W / 2), H - 5)
    h.check(not view.zen, "a tap below the board: zen mode off")
    zenOn()
    h.tapWidget(sq("d7")); h.tapWidget(sq("d5"))
    h.check(view.zen and history() == "e4 d5", "zen: taps on the board play moves: " .. history())
    view:toggleZen(); h.settle()

    -- against Stockfish with a clock: both clocks upright, at the right
    view:startGame(require("pkplay").new({ opponent = "engine", side = "w", level = 1500, face = true,
        clock = "5+0" }, { engine = view.has_engine }))
    h.settle()
    h.check(view.play:vsEngine() and clock("w").edge == "right" and clock("b").edge == "right"
        and not upside("w") and not upside("b"), "against Stockfish: both clocks upright, at the right")

    view:onClose()
    h.settle()
end
