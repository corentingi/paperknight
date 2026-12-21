-- Screenshots for the README that no test scenario takes (not part of
-- `make e2e`): make e2e E2E_SCENARIOS=tools/emulator/shots/readme.lua,
-- then copy build/e2e/readme-*.png to docs/screenshots/ (without the
-- prefix) (docs/development.md).
return function(h)
    local PkAnalysis = require("pkanalysis")
    -- an Italian Game (the line of the study fixture, python-chess checked)
    local view = PkAnalysis.show{}
    h.settle()
    for _, san in ipairs({ "e4", "e5", "Nf3", "Nc6", "Bc4", "Bc5", "c3", "Nf6", "d4", "exd4",
                           "cxd4", "Bb4+", "Bd2", "Bxd2+", "Nbxd2", "d5" }) do
        local m = view.game.move(san)
        h.check(m, "move " .. san)
        view.board:updateBoard()
        view:onBoardMove(m)
    end
    h.settle()
    h.shot("readme-analysis")
    view:onClose()
    h.settle()

    -- zen mode, face to face with a clock: an Italian Game, Black's clock
    -- running (python-chess checked)
    local pk = h.ui.paperknight
    local play = pk:startGame{}
    h.settle()
    if play.setup then play.setup:onClose(); h.settle() end
    play:startGame(require("pkplay").new({ opponent = "human", side = "w", level = 1500, face = true,
        clock = "5+0" }, { engine = false }))
    h.settle()
    local function sq(s) return play.board.table:getButtonById(play.board.chessToId(s)) end
    for _, m in ipairs({ { "e2", "e4" }, { "e7", "e5" }, { "g1", "f3" }, { "b8", "c6" }, { "f1", "c4" } }) do
        h.tapWidget(sq(m[1])); h.tapWidget(sq(m[2])); h.settle()
    end
    h.check(table.concat(play.game.history(), " ") == "e4 e5 Nf3 Nc6 Bc4", "the Italian Game")
    play:toggleZen(); h.settle()
    h.shot("readme-zen")
    play:toggleZen(); h.settle()
    play:onClose()
    h.settle()
end
