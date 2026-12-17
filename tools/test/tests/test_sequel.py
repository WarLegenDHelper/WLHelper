"""T-93: a quest named like one of its prerequisites reads "(follow-up, turn in to X)"; renumbered
Forever quests from the newid reports are in the data."""
LOCALES = ('frFR', 'enUS')


def run(Game, ok):
    g = Game()
    lua = g.lua
    lua.globals().ROOT = g.ns
    r = lua.eval(r'''function()
      local ns = ROOT
      return ns.QNameSeq(3374), ns.QNameSeq(3373), tostring(ns.IsSequel(3373)),
        tostring(ns.FOREVER_IDS[84205]), tostring(ns.FOREVER_IDS[4601]), tostring(ns.StartItem(ns.Q[3374]) ~= nil)
    end''')()
    print('     ', r)
    ok(('suite' in r[0] or 'follow-up' in r[0]) and 'Itharius' in r[0], 'the second Essence of Eranikus says follow-up and Itharius')
    ok('suite' not in r[1] and 'follow-up' not in r[1], 'the first one keeps its plain name')
    ok(r[2] == 'false', 'a quest with no same-named prerequisite is no follow-up')
    ok(r[5] == 'true', 'the second Essence starts from the Oathstone')
    ok(r[3] == 'Saving the Best for Last' and r[4] == 'The Sparklematic 5200!', 'renumbered quests from the reports are known')
