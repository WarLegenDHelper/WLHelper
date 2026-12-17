"""Settings > Dungeons: "Boss et rares en entrant dans un donjon" turns off the bosses panel that opens
by itself in a dungeon (report: "comment je desactive ça c'est chiant"). On by default; a click turns
it off (WLDTDB.bossAuto = false) and closes the panel if it is open; a second click turns it on."""
LOCALES = ('frFR', 'enUS')


def run(Game, ok):
    g = Game()
    g.call('SlashCmdList["WLDUNGEONTOOL"]("reglages")')
    label = 'Boss et rares en entrant dans un donjon' if g.locale == 'frFR' else None
    r = g.lua.eval(r'''function(label)
        for _, f in ipairs(STUB.frames) do
            if type(rawget(f, "Build")) == "function" and rawget(f, "built") == false then pcall(f.Build, f) end
        end
        local hidden = 0
        local realHide = WLH.HideBosses
        WLH.HideBosses = function(...) hidden = hidden + 1; return realHide(...) end
        local rows = {}
        for _, f in ipairs(STUB.frames) do
            local sw = rawget(f, "switch")
            if sw then
                for _, c in ipairs(f._children) do
                    local t = rawget(c, "_text")
                    if type(t) == "string" and (t:find("Boss et rares", 1, true) or t:find("Bosses and rares", 1, true)) then rows[#rows + 1] = sw end
                end
            end
        end
        local sw = rows[1]
        if not sw then return "no row", 0 end
        WLDTDB = WLDTDB or {}
        local before = tostring(WLDTDB.bossAuto)
        sw:Update()
        local onFirst = tostring(sw.on)
        sw:Click("LeftButton")
        local afterOff = tostring(WLDTDB.bossAuto)
        sw:Click("LeftButton")
        local afterOn = tostring(WLDTDB.bossAuto)
        WLH.HideBosses = realHide
        return table.concat({ #rows, before, onFirst, afterOff, afterOn }, ","), hidden
    end''')(label)
    parts = r[0].split(',')
    ok(parts[0] == '1', 'the switch is on the Dungeons page, once (%s)' % r[0])
    if len(parts) < 5:
        return
    ok(parts[1] == 'nil' and parts[2] == 'true', 'on by default')
    ok(parts[3] == 'false' and r[1] >= 1, 'a click turns it off and closes the panel')
    ok(parts[4] == 'true', 'a second click turns it back on')
