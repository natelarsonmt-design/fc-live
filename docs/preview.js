/* HomestandLIVE iPhone preview.
   Renders the iPhone app (the SwiftUI screens in iOS/Views) into a 390x844
   point stage inside a phone frame. Tap and scroll like a phone; AirPlay
   sends the game to the TV beside it. A guided tour runs on first view. */
(function () {
  'use strict';

  const stage = document.getElementById('stage');
  const screen = document.getElementById('screen');
  const tvEl = document.getElementById('tv');
  const tvBox = document.getElementById('tvBox');
  const tvLabel = document.getElementById('tvLabel');
  const capEl = document.getElementById('caption');
  const tourBtn = document.getElementById('tourBtn');
  if (!stage || !screen) return;

  const W = 390;
  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---------- sample data (illustration only) ----------

  // Schools, as in Shared/SampleData.swift and Shared/CascadeSample.swift:
  // [name, abbreviation, color, nickname, hometown, badge text]
  const S = {
    // Frontier Conference
    acu: ['Arizona Christian', 'ACU', '#8B0E04', 'Firestorm', 'Glendale, Ariz.'],
    bell: ['Bellevue', 'BELL', '#46166B', 'Bruins', 'Bellevue, Neb.'],
    bsc: ['Bismarck State', 'BSC', '#F4633A', 'Mystics', 'Bismarck, N.D.'],
    carroll: ['Carroll', 'CARR', '#5E2129', 'Fighting Saints', 'Helena, Mont.'],
    cofi: ['College of Idaho', 'C of I', '#4B2E83', 'Yotes', 'Caldwell, Idaho', 'C·I'],
    dakst: ['Dakota State', 'DAKST', '#00447C', 'Trojans', 'Madison, S.D.', 'DAK'],
    dsu: ['Dickinson State', 'DSU', '#003A70', 'Blue Hawks', 'Dickinson, N.D.'],
    eou: ['Eastern Oregon', 'EOU', '#00335B', 'Mountaineers', 'La Grande, Ore.'],
    mayv: ['Mayville State', 'MAYV', '#003057', 'Comets', 'Mayville, N.D.'],
    mtech: ['Montana Tech', 'MTECH', '#1E5945', 'Orediggers', 'Butte, Mont.', 'MT'],
    umw: ['Montana Western', 'UMW', '#A6192E', 'Bulldogs', 'Dillon, Mont.'],
    msun: ['MSU-Northern', 'MSUN', '#6A1F44', 'Lights', 'Havre, Mont.'],
    uprov: ['Providence', 'UP', '#6B1F2A', 'Argos', 'Great Falls, Mont.'],
    rocky: ['Rocky Mountain', 'RMC', '#006341', 'Battlin’ Bears', 'Billings, Mont.'],
    simp: ['Simpson', 'SIMP', '#A6192E', 'Red Hawks', 'Redding, Calif.'],
    sou: ['Southern Oregon', 'SOU', '#9D2235', 'Raiders', 'Ashland, Ore.'],
    vcsu: ['Valley City State', 'VCSU', '#8A1538', 'Vikings', 'Valley City, N.D.'],
    // Cascade Collegiate Conference (C of I, Eastern Oregon and Southern Oregon above)
    bush: ['Bushnell', 'BU', '#004B87', 'Beacons', 'Eugene, Ore.'],
    corban: ['Corban', 'CRB', '#002D72', 'Warriors', 'Salem, Ore.'],
    tesc: ['Evergreen', 'TESC', '#00573F', 'Geoducks', 'Olympia, Wash.'],
    lcsc: ['Lewis-Clark State', 'LCSC', '#002F6C', 'Warriors', 'Lewiston, Idaho'],
    nu: ['Northwest', 'NU', '#1C3F94', 'Eagles', 'Kirkland, Wash.'],
    oit: ['Oregon Tech', 'OIT', '#003865', 'Owls', 'Klamath Falls, Ore.'],
    wwu: ['Walla Walla', 'WWU', '#00205B', 'Wolves', 'College Place, Wash.'],
    wpc: ['Warner Pacific', 'WPC', '#00539B', 'Knights', 'Portland, Ore.'],
    // National-tournament opponents
    uc: ['Cumberlands', 'UC', '#6A1F44', 'Patriots', 'Williamsburg, Ky.'],
    tay: ['Taylor', 'TAY', '#4B2E83', 'Trojans', 'Upland, Ind.'],
    mid: ['Midland', 'MID', '#E87722', 'Warriors', 'Fremont, Neb.'],
    ouaz: ['Ottawa (Ariz.)', 'OUAZ', '#333333', 'Spirit', 'Surprise, Ariz.'],
    cmu: ['Central Methodist', 'CMU', '#4B2E83', 'Eagles', 'Fayette, Mo.'],
    twu: ['Tennessee Wesleyan', 'TWU', '#582C83', 'Bulldogs', 'Athens, Tenn.'],
    okwu: ['Oklahoma Wesleyan', 'OKWU', '#B3121B', 'Eagles', 'Bartlesville, Okla.']
  };
  // Every sport either conference lists (Sport in Shared/Models.swift).
  const SPORT = {
    fb: 'Football', mbb: "Men's Basketball", wbb: "Women's Basketball", vb: 'Volleyball', wbv: 'Beach Volleyball',
    msoc: "Men's Soccer", wsoc: "Women's Soccer", base: 'Baseball', soft: 'Softball',
    wr: 'Wrestling', wwr: "Women's Wrestling", mgolf: "Men's Golf", wgolf: "Women's Golf",
    mxc: "Men's Cross Country", wxc: "Women's Cross Country", xc: 'Cross Country',
    mit: "Men's Indoor Track", wit: "Women's Indoor Track", mot: "Men's Outdoor Track", wot: "Women's Outdoor Track", tf: 'Track & Field'
  };
  // Golf, cross country and track are meets: a field of teams, not a matchup.
  const MEET_SPORTS = ['mgolf', 'wgolf', 'mxc', 'wxc', 'xc', 'mit', 'wit', 'mot', 'wot', 'tf'];
  // When a sport has nothing on this week, say where it stands in its year.
  const SEASON_NOTE = {
    base: 'Baseball starts in February. Until then the app shows last spring’s final standings.',
    soft: 'Softball starts in February. Until then the app shows last spring’s final standings.',
    wbv: 'Beach volleyball starts in March.',
    mot: 'Outdoor track starts in March.', wot: 'Outdoor track starts in March.', tf: 'Track & field opens its indoor season this month.',
    mgolf: 'Golf’s spring season starts in March.', wgolf: 'Golf’s spring season starts in March.',
    mxc: 'Cross country finished at NAIA nationals in November.', wxc: 'Cross country finished at NAIA nationals in November.',
    xc: 'Cross country finished at NAIA nationals in November.',
    fb: 'Football is in the NAIA playoffs.', msoc: 'The soccer season is over.', wsoc: 'The soccer season is over.'
  };

  // The conference wheel (Shared/Conference.swift).
  const CONF = {
    frontier: { name: 'Frontier Conference', short: 'Frontier', abbr: 'FC', color: '#1F4E8C', region: 'Montana · Idaho · Oregon · the Dakotas' },
    cascade: { name: 'Cascade Collegiate Conference', short: 'Cascade', abbr: 'CCC', color: '#2E7D5B', region: 'Oregon · Washington · Idaho' }
  };
  const CONF_ORDER = ['frontier', 'cascade'];
  // What the store version offers (Edition in Shared/Conference.swift):
  // the Frontier only for now, so launch goes straight to Home and there is
  // no conference switch. Add conferences here and the wheel comes back.
  const EDITION = ['frontier'];
  const PICKS = EDITION.length > 1;

  const DATA = {
    // Football is in the NAIA playoffs, so it leads Home (as Spotlight ranks it in the app).
    frontier: {
      games: {
        f1: { sp: 'fb', a: 'mtech', h: 'cofi', as: 21, hs: 17, st: 'live', per: '3rd Qtr · 6:12', np: 3, la: [7, 7, 7], lh: [3, 14, 0], ar: '11-1', hr: '11-0', rka: 4, rkh: 1, pst: 'NAIA Quarterfinal', when: 'Thursday, Dec 3 · 5:00 PM' },
        g1: { sp: 'mbb', a: 'carroll', h: 'mtech', as: 51, hs: 54, st: 'live', per: '2nd Half · 8:42', np: 2, la: [30, 21], lh: [28, 26], ar: '6-2', hr: '7-1', rka: 14, rkh: 6, when: 'Thursday, Dec 3 · 7:30 PM' },
        g2: { sp: 'wbb', a: 'uprov', h: 'rocky', as: 38, hs: 41, st: 'live', per: '3rd Qtr · 4:15', np: 3, ar: '8-1', hr: '5-3', rka: 19, when: 'Thursday, Dec 3 · 6:00 PM' },
        g3: { sp: 'mbb', a: 'dakst', h: 'mayv', as: 33, hs: 29, st: 'live', per: '1st Half · 2:30', np: 1, ar: '6-5', hr: '7-4', when: 'Thursday, Dec 3 · 7:00 PM' },
        g4: { sp: 'wbb', a: 'bsc', h: 'dsu', as: 22, hs: 25, st: 'live', per: '2nd Qtr · 5:51', np: 2, ar: '4-6', hr: '5-6', when: 'Thursday, Dec 3 · 6:00 PM' },
        u1: { sp: 'wbb', a: 'dakst', h: 'vcsu', st: 'upcoming', ar: '7-4', hr: '3-7', when: 'Fri, Dec 4 · 5:30 PM' },
        u2: { sp: 'mbb', a: 'msun', h: 'umw', st: 'upcoming', ar: '3-5', hr: '4-6', when: 'Fri, Dec 4 · 7:30 PM' },
        u3: { sp: 'wbb', a: 'mtech', h: 'carroll', st: 'upcoming', ar: '8-2', hr: '10-2', rka: 6, rkh: 11, when: 'Sat, Dec 5 · 1:00 PM' },
        u4: { sp: 'mbb', a: 'rocky', h: 'uprov', st: 'upcoming', ar: '4-5', hr: '5-4', when: 'Sat, Dec 5 · 3:00 PM' },
        u5: { sp: 'wbb', a: 'mayv', h: 'bell', st: 'upcoming', ar: '5-5', hr: '6-4', when: 'Sat, Dec 5 · 5:00 PM' },
        u6: { sp: 'mbb', a: 'vcsu', h: 'dsu', st: 'upcoming', ar: '2-8', hr: '6-4', when: 'Sat, Dec 5 · 7:00 PM' },
        d1: { sp: 'wbb', a: 'carroll', h: 'mtech', as: 70, hs: 63, st: 'final', per: 'Final', np: 4, la: [18, 15, 20, 17], lh: [14, 19, 12, 18], ar: '10-2', hr: '8-2', rka: 11, rkh: 6, when: 'Thursday, Dec 3 · 5:30 PM' },
        r1: { sp: 'mbb', a: 'dsu', h: 'bell', as: 68, hs: 72, st: 'final', per: 'Final', ar: '6-4', hr: '6-3', when: 'Wednesday, Dec 2 · 7:00 PM' },
        r2: { sp: 'wbb', a: 'carroll', h: 'umw', as: 61, hs: 57, st: 'final', per: 'Final', ar: '9-2', hr: '4-6', when: 'Wednesday, Dec 2 · 5:30 PM' },
        r5: { sp: 'fb', a: 'eou', h: 'mtech', as: 0, hs: 28, st: 'final', per: 'Final', ar: '9-3', hr: '11-1', rka: 17, rkh: 4, pst: 'NAIA Second Round', when: 'Saturday, Nov 28 · 1:00 PM' },
        r6: { sp: 'fb', a: 'vcsu', h: 'cofi', as: 7, hs: 49, st: 'final', per: 'Final', ar: '8-3', hr: '11-0', rkh: 1, pst: 'NAIA Second Round', when: 'Saturday, Nov 28 · 12:00 PM' },
        r3: { sp: 'mbb', a: 'mayv', h: 'rocky', as: 80, hs: 77, st: 'final', per: 'Final', ar: '7-4', hr: '4-5', when: 'Saturday, Nov 28 · 7:00 PM' },
        r4: { sp: 'wbb', a: 'vcsu', h: 'dsu', as: 64, hs: 70, st: 'final', per: 'Final', ar: '3-7', hr: '5-6', when: 'Saturday, Nov 28 · 5:00 PM' },
        // Indoor track opens: one card per meet, every conference team entered
        t1: { sp: 'wit', meet: 'Mike Thorson Open', ent: [['vcsu'], ['mayv'], ['dsu']], st: 'upcoming', where: 'Valley City, N.D.', when: 'Fri, Dec 4 · All day' },
        t2: { sp: 'mit', meet: 'Mike Thorson Open', ent: [['vcsu'], ['mayv'], ['dsu']], st: 'upcoming', where: 'Valley City, N.D.', when: 'Fri, Dec 4 · All day' }
      },
      hero: 'f1',
      live: ['f1', 'g1', 'g2', 'g3', 'g4'],
      playoffsTitle: 'NAIA Football Playoffs',
      playoffs: ['f1', 'r5', 'r6'],
      upcoming: ['u1', 'u2', 'u3', 'u4', 'u5', 'u6', 't1', 't2'],
      replays: ['d1', 'r1', 'r2', 'r5', 'r6', 'r3', 'r4'],
      days: [
        ['Saturday, Nov 28', ['r5', 'r6', 'r3', 'r4']],
        ['Yesterday', ['r1', 'r2']],
        ['Today', ['f1', 'g1', 'g2', 'g3', 'g4', 'd1']],
        ['Tomorrow', ['t1', 't2', 'u1', 'u2']],
        ['Saturday, Dec 5', ['u3', 'u4', 'u5', 'u6']]
      ],
      stories: [
        { sp: 'fb', d: 'Dec 1', h: 'College of Idaho and Montana Tech advance to the NAIA quarterfinals' },
        { sp: 'mbb', d: 'Dec 1', h: 'Weekend preview: five conference matchups to watch' },
        { sp: 'wbb', d: 'Nov 30', h: 'Players of the Week named for women’s basketball' },
        { sp: 'mbb', d: 'Nov 30', h: 'Standings tighten as conference play heats up' }
      ],
      // [school, rank, conference, overall, clinched, division]; football is split East/West.
      standings: {
        fb: [['mtech', 4, '6-0', '11-1', true, 'East'], ['rocky', 0, '4-2', '5-5', false, 'East'], ['dsu', 0, '4-2', '5-6', false, 'East'],
          ['dakst', 0, '3-3', '7-4', false, 'East'], ['mayv', 0, '3-3', '7-4', false, 'East'], ['vcsu', 0, '3-3', '8-3', false, 'East'],
          ['msun', 0, '0-6', '0-11', false, 'East'],
          ['cofi', 1, '6-0', '11-0', true, 'West'], ['eou', 17, '5-1', '9-3', false, 'West'], ['carroll', 14, '4-2', '7-3', false, 'West'],
          ['sou', 0, '3-3', '6-5', false, 'West'],
          ['acu', 0, '2-4', '4-7', false, 'West'], ['umw', 0, '1-5', '3-7', false, 'West'], ['simp', 0, '0-6', '1-10', false, 'West']],
        mbb: [['mtech', 6, '4-0', '7-1'], ['carroll', 14, '3-1', '6-2'], ['dsu', 0, '3-1', '6-4'], ['mayv', 0, '2-2', '7-4'],
          ['bell', 0, '2-2', '6-3'], ['uprov', 0, '2-2', '5-4'], ['dakst', 0, '2-2', '6-5'], ['rocky', 0, '1-3', '4-5'],
          ['umw', 0, '1-3', '4-6'], ['msun', 0, '1-3', '3-5'], ['bsc', 0, '1-3', '3-6'], ['vcsu', 0, '0-4', '2-8']],
        wbb: [['uprov', 19, '4-0', '8-1'], ['carroll', 11, '4-1', '10-2'], ['mtech', 6, '3-2', '8-2'], ['dakst', 0, '2-2', '7-4'],
          ['bell', 0, '2-2', '6-4'], ['dsu', 0, '2-2', '5-6'], ['mayv', 0, '2-2', '5-5'], ['rocky', 0, '1-3', '5-3'],
          ['bsc', 0, '1-3', '4-6'], ['vcsu', 0, '1-3', '3-7'], ['msun', 0, '1-3', '2-7'], ['umw', 0, '0-4', '4-6']],
        vb: [['carroll', 0, '20-2', '26-6', true], ['uprov', 0, '18-4', '22-9'], ['dsu', 0, '16-6', '21-10'], ['bell', 0, '15-7', '20-11'],
          ['dakst', 0, '13-9', '17-14'], ['mayv', 0, '12-10', '15-15'], ['rocky', 0, '10-12', '13-17'], ['mtech', 0, '9-13', '12-18'],
          ['vcsu', 0, '7-15', '9-21'], ['bsc', 0, '5-17', '8-22'], ['umw', 0, '4-18', '6-24'], ['msun', 0, '3-19', '4-26']]
      },
      season: { fb: '2026', mbb: '2026-27', wbb: '2026-27', vb: '2026' },
      // Full members play every sport; affiliates play Frontier football only.
      full: ['bell', 'bsc', 'carroll', 'dakst', 'dsu', 'mayv', 'mtech', 'umw', 'msun', 'uprov', 'rocky', 'vcsu'],
      affiliates: ['acu', 'cofi', 'eou', 'simp', 'sou'],
      affiliateLabel: 'Football affiliates',
      // Every Frontier sport, in-season first (fcsports.org).
      scoreSports: ['fb', 'mbb', 'wbb', 'wit', 'mit', 'vb', 'base', 'soft', 'mgolf', 'wgolf', 'mot', 'wot', 'mxc', 'wxc'],
      standSports: ['fb', 'mbb', 'wbb', 'vb', 'base', 'soft'],
      heroLine: 'Home leads with the biggest game on right now: tonight’s NAIA football quarterfinal.'
    },

    // Early December 2026: NAIA volleyball nationals lead Home. Standings are
    // the real tables from cascadeconference.org; scores are samples.
    cascade: {
      games: {
        v1: { sp: 'vb', a: 'sou', h: 'lcsc', as: 1, hs: 1, st: 'live', per: 'Set 3 · 14-11', np: 3, la: [25, 22, 11], lh: [21, 25, 14], ar: '25-10', hr: '22-9', pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Thursday, Dec 3 · 12:00 PM' },
        v2: { sp: 'vb', a: 'cofi', h: 'uc', as: 2, hs: 0, st: 'live', per: 'Set 3 · 9-6', np: 3, la: [25, 25, 9], lh: [19, 22, 6], ar: '27-3', hr: '24-8', pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Thursday, Dec 3 · 12:15 PM' },
        x1: { sp: 'vb', a: 'tay', h: 'cofi', st: 'upcoming', ar: '25-7', hr: '27-3', pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Fri, Dec 4 · 10:00 AM' },
        x2: { sp: 'vb', a: 'corban', h: 'sou', st: 'upcoming', ar: '25-9', hr: '25-10', rka: 4, pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Fri, Dec 4 · 10:00 AM' },
        x3: { sp: 'vb', a: 'mid', h: 'eou', st: 'upcoming', ar: '26-6', hr: '34-2', pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Fri, Dec 4 · 1:30 PM' },
        s1: { sp: 'wsoc', a: 'cmu', h: 'cofi', st: 'upcoming', ar: '15-4', hr: '20-3', pst: 'NAIA Women’s Soccer Championships', where: 'Decatur, Ala.', when: 'Fri, Dec 4 · 8:00 AM' },
        b1: { sp: 'wbb', a: 'cofi', h: 'wwu', st: 'upcoming', ar: '2-5', hr: '0-5', when: 'Fri, Dec 4 · 12:00 PM' },
        b2: { sp: 'mbb', a: 'cofi', h: 'wwu', st: 'upcoming', ar: '7-1', hr: '0-7', when: 'Fri, Dec 4 · 2:00 PM' },
        b3: { sp: 'wbb', a: 'eou', h: 'lcsc', st: 'upcoming', ar: '4-4', hr: '5-3', when: 'Fri, Dec 4 · 5:30 PM' },
        b4: { sp: 'mbb', a: 'eou', h: 'lcsc', st: 'upcoming', ar: '6-1', hr: '5-3', when: 'Fri, Dec 4 · 7:30 PM' },
        b5: { sp: 'mbb', a: 'wpc', h: 'bush', st: 'upcoming', ar: '2-3', hr: '4-5', when: 'Sat, Dec 5 · 6:00 PM' },
        w1: { sp: 'wr', a: 'corban', h: 'sou', st: 'upcoming', ar: '2-2', hr: '3-1', when: 'Sat, Dec 5 · 7:00 PM' },
        w2: { sp: 'wwr', meet: 'Southern Oregon Open', ent: [['sou'], ['corban']], st: 'upcoming', where: 'Ashland, Ore.', when: 'Mon, Dec 7 · All day' },
        w3: { sp: 'wr', meet: 'Clackamas Open', ent: [['sou', '2nd of 12 Teams'], ['corban', '5th of 12 Teams']], st: 'final', where: 'Oregon City, Ore.', when: 'Sunday, Nov 29 · All day' },
        p1: { sp: 'vb', a: 'ouaz', h: 'eou', as: 0, hs: 3, st: 'final', per: 'Final', np: 3, la: [18, 20, 15], lh: [25, 25, 25], ar: '22-11', hr: '34-2', pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Wednesday, Dec 2 · 4:30 PM' },
        p2: { sp: 'vb', a: 'corban', h: 'lcsc', as: 1, hs: 3, st: 'final', per: 'Final', np: 4, la: [21, 25, 18, 22], lh: [25, 23, 25, 25], ar: '25-9', hr: '22-9', rka: 4, pst: 'NAIA Volleyball Championships', where: 'Sioux City, Iowa', when: 'Wednesday, Dec 2 · 1:00 PM' },
        d1: { sp: 'wbb', a: 'bush', h: 'corban', as: 51, hs: 68, st: 'final', per: 'Final', np: 4, la: [12, 14, 11, 14], lh: [17, 18, 15, 18], ar: '2-6', hr: '6-2', when: 'Tuesday, Dec 1 · 5:30 PM' },
        d2: { sp: 'mbb', a: 'bush', h: 'corban', as: 72, hs: 70, st: 'final', per: 'Final', np: 2, la: [34, 38], lh: [36, 34], ar: '4-5', hr: '3-4', when: 'Tuesday, Dec 1 · 7:30 PM' },
        s2: { sp: 'wsoc', a: 'cofi', h: 'twu', as: 3, hs: 0, st: 'final', per: 'Final', np: 2, la: [1, 2], lh: [0, 0], ar: '20-3', hr: '14-6', pst: 'NAIA Women’s Soccer Championships', where: 'Decatur, Ala.', when: 'Monday, Nov 30 · 1:00 PM' },
        s3: { sp: 'msoc', a: 'rocky', h: 'okwu', as: 1, hs: 1, st: 'final', per: 'Final', np: 2, la: [0, 1], lh: [1, 0], ar: '14-0-5', hr: '13-4-2', pst: 'NAIA Men’s Soccer Championships', where: 'Orange Beach, Ala.', when: 'Monday, Nov 30 · 1:00 PM' }
      },
      hero: 'v1',
      live: ['v1', 'v2'],
      playoffsTitle: 'NAIA Volleyball Championships',
      playoffs: ['v1', 'v2', 'x1', 'x2', 'x3', 'p1', 'p2'],
      upcoming: ['x1', 'x2', 'x3', 's1', 'b1', 'b2', 'b3', 'b4', 'b5', 'w1', 'w2'],
      replays: ['p1', 'p2', 'd2', 'd1', 's2', 's3'],
      days: [
        ['Sunday, Nov 29', ['w3']],
        ['Monday, Nov 30', ['s2', 's3']],
        ['Tuesday, Dec 1', ['d1', 'd2']],
        ['Yesterday', ['p2', 'p1']],
        ['Today', ['v1', 'v2']],
        ['Tomorrow', ['s1', 'x1', 'x2', 'b1', 'b2', 'x3', 'b3', 'b4']],
        ['Saturday, Dec 5', ['b5', 'w1']],
        ['Monday, Dec 7', ['w2']]
      ],
      stories: [
        { sp: 'vb', d: 'Dec 2', h: 'Eastern Oregon sweeps Ottawa to open pool play at volleyball nationals' },
        { sp: 'vb', d: 'Dec 2', h: 'LC State takes down No. 4 Corban on the national stage' },
        { sp: 'mbb', d: 'Dec 1', h: 'Bushnell’s late three edges Corban in the conference opener' },
        { sp: 'wsoc', d: 'Nov 30', h: 'College of Idaho women’s soccer advances at the NAIA Championships' },
        { sp: 'wr', d: 'Nov 29', h: 'Southern Oregon wrestling takes second at the Clackamas Open' }
      ],
      standings: {
        vb: [['cofi', 0, '18-2', '26-3', true], ['eou', 0, '18-2', '33-2', true], ['corban', 0, '16-4', '25-8'], ['sou', 0, '13-7', '24-10'],
          ['lcsc', 0, '12-8', '21-9'], ['bush', 0, '12-8', '18-12'], ['oit', 0, '9-11', '15-14'], ['wwu', 0, '5-15', '5-18'],
          ['nu', 0, '5-15', '9-20'], ['tesc', 0, '2-18', '3-21'], ['wpc', 0, '0-20', '0-21']],
        mbb: [['bush', 0, '1-0', '4-5'], ['cofi', 0, '0-0', '7-1'], ['eou', 0, '0-0', '6-1'], ['oit', 0, '0-0', '6-2'],
          ['sou', 0, '0-0', '6-2'], ['lcsc', 0, '0-0', '5-3'], ['nu', 0, '0-0', '3-2'], ['corban', 0, '0-1', '3-4'],
          ['wpc', 0, '0-0', '2-3'], ['tesc', 0, '0-0', '0-0'], ['wwu', 0, '0-0', '0-7']],
        wbb: [['corban', 0, '1-0', '6-2'], ['oit', 0, '0-0', '5-2'], ['nu', 0, '0-0', '4-2'], ['lcsc', 0, '0-0', '5-3'],
          ['eou', 0, '0-0', '4-4'], ['sou', 0, '0-0', '4-4'], ['cofi', 0, '0-0', '2-5'], ['bush', 0, '0-1', '2-6'],
          ['tesc', 0, '0-0', '1-4'], ['wpc', 0, '0-0', '1-5'], ['wwu', 0, '0-0', '0-5']],
        msoc: [['rocky', 0, '11-0-1', '14-0-5', true], ['carroll', 0, '8-3-1', '9-6-2'], ['sou', 0, '7-3-2', '13-4-3'],
          ['eou', 0, '6-2-4', '10-4-6'], ['cofi', 0, '6-2-4', '6-6-5'], ['bush', 0, '6-3-3', '10-4-5'], ['oit', 0, '4-5-3', '7-5-7'],
          ['wpc', 0, '4-7-1', '6-9-3'], ['wwu', 0, '3-6-3', '3-9-3'], ['tesc', 0, '3-8-1', '5-8-3'], ['corban', 0, '2-6-4', '5-6-4'],
          ['uprov', 0, '2-9-1', '2-11-1'], ['nu', 0, '2-10', '4-12-1']],
        wsoc: [['cofi', 0, '10-2', '19-3', true], ['sou', 0, '8-2-2', '12-3-6'], ['rocky', 0, '8-4', '8-8-2'], ['eou', 0, '8-4', '13-6-1'],
          ['nu', 0, '8-4', '9-7'], ['carroll', 0, '6-2-4', '7-4-7'], ['corban', 0, '5-5-2', '7-9-3'], ['bush', 0, '5-6-1', '6-8-3'],
          ['wpc', 0, '4-5-3', '5-6-4'], ['uprov', 0, '4-8', '4-11'], ['oit', 0, '2-7-3', '5-9-3'], ['tesc', 0, '1-9-2', '1-10-3'],
          ['wwu', 0, '0-11-1', '0-12-1']],
        // Last spring's final table (cascadeconference.org)
        wbv: [['sou', 0, '14-1', '24-3', true], ['corban', 0, '13-2', '28-8'], ['cofi', 0, '7-8', '7-10'],
          ['bush', 0, '7-8', '9-14'], ['nu', 0, '4-11', '4-11'], ['simp', 0, '0-15', '0-21']]
      },
      season: { vb: '2026', mbb: '2026-27', wbb: '2026-27', msoc: '2026', wsoc: '2026', wbv: '2026' },
      // Full members play every sport; Carroll, Providence and Rocky Mountain play
      // Cascade soccer, and Simpson plays Cascade beach volleyball.
      full: ['bush', 'cofi', 'corban', 'eou', 'tesc', 'lcsc', 'nu', 'oit', 'sou', 'wwu', 'wpc'],
      affiliates: ['carroll', 'uprov', 'rocky', 'simp'],
      affiliateLabel: 'Soccer & beach volleyball affiliates',
      // Every Cascade sport, in-season first (cascadeconference.org).
      scoreSports: ['vb', 'mbb', 'wbb', 'wr', 'wwr', 'wsoc', 'msoc', 'tf', 'base', 'soft', 'wbv', 'mgolf', 'wgolf', 'xc'],
      standSports: ['vb', 'mbb', 'wbb', 'msoc', 'wsoc', 'base', 'soft', 'wbv'],
      heroLine: 'In the Cascade, the NAIA volleyball nationals lead Home this week.'
    }
  };
  let conf = 'frontier';
  let D = DATA[conf];
  const STORY_TEXT = 'Sample story. In the app, headlines come from the conference and school sites, and the full story opens on their site.';
  const DISCLAIMER = 'HomestandLIVE is an independent app. It is not affiliated with, endorsed by, or sponsored by the NAIA, any athletic conference, or any member school.';

  // ---------- icons ----------

  const P = (d, w) => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="' + (w || 2) + '" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + d + '</svg>';
  const STAR = 'M12 3.2l2.7 5.5 6 .9-4.35 4.25 1 6L12 17l-5.35 2.85 1-6L3.3 9.6l6-.9z';
  const IC = {
    home: P('<path d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z"/>'),
    scores: P('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M12 5v14"/><circle cx="12" cy="12" r="2.5"/>'),
    standings: P('<path d="M10 6h11M10 12h11M10 18h11M4 4.5h1.5V8M4 8h3M4 15.5c0-1 1-1.5 1.7-1.5S7 14.6 7 15.3c0 1.2-3 1.7-3 3.2h3"/>'),
    news: P('<path d="M4 4h13v16H6a2 2 0 0 1-2-2z"/><path d="M17 8h3v10a2 2 0 0 1-2 2M8 8h5M8 12h5M8 16h3"/>'),
    star: P('<path d="' + STAR + '"/>'),
    starf: P('<path d="' + STAR + '" fill="currentColor"/>'),
    football: P('<path d="M4.5 19.5c-1.5-5 1-11 6-13.5 3-1.5 6.5-1.8 9-1 1.5 5-1 11-6 13.5-3 1.5-6.5 1.8-9 1z"/><path d="m9 15 6-6M10.5 11.5l2 2M12.5 9.5l2 2"/>'),
    basketball: P('<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3v18M5.6 5.6a9 9 0 0 1 0 12.8M18.4 5.6a9 9 0 0 0 0 12.8"/>'),
    volleyball: P('<circle cx="12" cy="12" r="9"/><path d="M12 3c-1 4 0 7.5 3 10M5.2 17.6c3.2-2.6 7-3.6 11-3M20.4 9.8c-3.8-1.2-7.5-.6-10.6 2"/>'),
    soccer: P('<circle cx="12" cy="12" r="9"/><path d="m12 7.5 4 2.9-1.5 4.7h-5L8 10.4z"/><path d="M12 3v4.5M16 10.4l4.3-1.4M14.5 15.1l2.6 3.9M9.5 15.1l-2.6 3.9M8 10.4 3.7 9"/>'),
    baseball: P('<circle cx="12" cy="12" r="9"/><path d="M7.5 4.2c1.8 2 2.8 4.8 2.8 7.8s-1 5.8-2.8 7.8M16.5 4.2c-1.8 2-2.8 4.8-2.8 7.8s1 5.8 2.8 7.8"/>'),
    wrestling: P('<circle cx="8" cy="5" r="2"/><circle cx="16.5" cy="7" r="2"/><path d="M8 7.5 6 13l3 2 1 6M8 7.5l6 2.5M14.5 9.5 13 14l-3 1M13 14l4 2.5 1 4.5M6 13l-3 2"/>'),
    run: P('<circle cx="14" cy="4.5" r="2"/><path d="m6 21 3.5-5.5 3 2.5V23M9.5 15.5 11 9l-3.5 1.5L5 13M11 9l3.5 1 2 3.5 3 .5M14.5 10l-2 5"/>'),
    golf: P('<path d="M9 21V3l8 3.5L9 10"/><path d="M5 21h10"/><circle cx="17" cy="18" r="1.6" fill="currentColor"/>'),
    beach: P('<path d="M4 13a8 8 0 0 1 16 0z"/><path d="M12 5v0M12 13l3.5 8M3 21h18"/>'),
    airplay: P('<path d="M5 17H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2h-1"/><path d="m12 15 5 6H7z" fill="currentColor"/>'),
    chev: P('<path d="m15 5-7 7 7 7"/>', 2.6),
    chevd: P('<path d="m6 9 6 6 6-6"/>', 2.6),
    check: P('<path d="m5 12.5 4.5 4.5L19 7"/>', 2.6),
    phone: P('<rect x="6" y="2" width="12" height="20" rx="3"/><path d="M11 18h2"/>'),
    tvset: P('<rect x="2" y="4" width="20" height="13" rx="2"/><path d="M8 21h8"/>'),
    tvplay: P('<rect x="2" y="5" width="20" height="13" rx="2"/><path d="m10 9 5 2.5-5 2.5z" fill="currentColor"/>'),
    safari: P('<circle cx="12" cy="12" r="9"/><path d="m15.5 8.5-2 5-5 2 2-5z"/>'),
    play: '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 4.5v15l12.5-7.5z" fill="currentColor"/></svg>',
    signal: '<svg viewBox="0 0 18 12" aria-hidden="true"><rect y="8" width="3" height="4" rx="1" fill="#fff"/><rect x="5" y="5.5" width="3" height="6.5" rx="1" fill="#fff"/><rect x="10" y="3" width="3" height="9" rx="1" fill="#fff"/><rect x="15" width="3" height="12" rx="1" fill="#fff"/></svg>',
    wifi: '<svg viewBox="0 0 16 12" aria-hidden="true"><path d="M8 11.6 5.6 9a3.4 3.4 0 0 1 4.8 0zM3.4 6.8a6.5 6.5 0 0 1 9.2 0l-1.4 1.5a4.5 4.5 0 0 0-6.4 0zM1 4.3a9.9 9.9 0 0 1 14 0l-1.4 1.5a7.9 7.9 0 0 0-11.2 0z" fill="#fff"/></svg>',
    battery: '<svg viewBox="0 0 27 13" aria-hidden="true"><rect x=".5" y=".5" width="23" height="12" rx="3.5" fill="none" stroke="rgba(255,255,255,.4)"/><rect x="2" y="2" width="17" height="9" rx="2" fill="#fff"/><path d="M25 4.5v4c.8-.3 1.5-1.1 1.5-2s-.7-1.7-1.5-2z" fill="rgba(255,255,255,.4)"/></svg>'
  };
  const TAB_ICON = { home: IC.home, scores: IC.scores, standings: IC.standings, news: IC.news, teams: IC.star };

  // ---------- small pieces (mirroring iOS/Views/Components.swift) ----------

  const name = (id) => S[id][0];
  const abbr = (id) => S[id][1];
  const color = (id) => S[id][2];
  const isLive = (g) => g.st === 'live';
  const sportIcon = (sp) => ({
    fb: IC.football, vb: IC.volleyball, wbv: IC.beach, msoc: IC.soccer, wsoc: IC.soccer, base: IC.baseball, soft: IC.baseball,
    wr: IC.wrestling, wwr: IC.wrestling, mgolf: IC.golf, wgolf: IC.golf
  }[sp] || (MEET_SPORTS.includes(sp) ? IC.run : IC.basketball));
  const isSoccer = (sp) => sp === 'msoc' || sp === 'wsoc';
  const liveTag = '<span class="ltag"><i></i>LIVE</span>';

  function badge(id, size) {
    return '<span class="badge" style="width:' + size + 'px;height:' + size + 'px;font-size:' + Math.round(size * 0.27) +
      'px;border-width:' + Math.max(1, size / 30).toFixed(1) + 'px;background:linear-gradient(135deg,' + color(id) + ',' + color(id) + 'a6)">' +
      (S[id][5] || abbr(id).slice(0, 4)) + '</span>';
  }

  /** "2nd Half · 8:42", "Final", "Fri 5:30 PM" */
  function statusLine(g) {
    if (isLive(g)) return g.per;
    if (g.st === 'final') return 'Final';
    if (g.meet) return g.when.split(' · ')[0];
    return g.when.split(',')[0] + ' ' + g.when.split(' · ')[1];
  }

  function teamLine(g, side, size) {
    const id = g[side];
    const sc = side === 'a' ? g.as : g.hs;
    const other = side === 'a' ? g.hs : g.as;
    const rk = side === 'a' ? g.rka : g.rkh;
    const lose = g.st === 'final' && sc < other;
    return '<div class="tline">' + badge(id, size || 28) + (rk ? '<span class="rk">#' + rk + '</span>' : '') +
      '<span class="tn">' + name(id) + '</span>' +
      (g.st !== 'upcoming' ? '<span class="ts' + (lose ? ' lose' : '') + '">' + sc + '</span>' : '') + '</div>';
  }

  /** A meet on a card or row: its name, then each conference team's finish
   *  ("2nd of 12 Teams"), best first (MeetLines in iOS/Views/Components.swift). */
  function meetLines(g, max, size) {
    const more = g.ent.length - max;
    return '<span class="mname">' + g.meet + '</span>' + g.ent.slice(0, max).map(([id, r]) =>
      '<span class="tline">' + badge(id, size) + '<span class="tn">' + name(id) + '</span>' + (r ? '<span class="mres">' + r + '</span>' : '') + '</span>').join('') +
      (more > 0 ? '<span class="mmore">+' + more + ' more</span>' : '');
  }

  const home = (g) => (g.meet ? g.ent[0][0] : g.h);

  function card(id) {
    const g = D.games[id];
    return '<button class="gcard" data-act="game:' + id + '" style="background:linear-gradient(135deg,' + color(home(g)) + '8c,rgba(255,255,255,.07))">' +
      '<span class="gctop"><span class="ic">' + sportIcon(g.sp) + '</span><span class="sp">' + (g.pst || SPORT[g.sp]) + '</span>' + (isLive(g) ? liveTag : '') + '</span>' +
      (g.meet ? meetLines(g, 2, 28) : teamLine(g, 'a') + teamLine(g, 'h')) +
      '<span class="gcfoot"><span class="' + (isLive(g) ? 'gd' : '') + '">' + statusLine(g) + '</span>' + (g.st !== 'upcoming' && !g.meet ? IC.tvplay : '') + '</span></button>';
  }

  function gameRow(id) {
    const g = D.games[id];
    return '<button class="grow" data-act="game:' + id + '"><span class="teams">' + (g.meet ? meetLines(g, 4, 26) : teamLine(g, 'a', 26) + teamLine(g, 'h', 26)) + '</span>' +
      '<span class="right">' + (isLive(g) ? liveTag : '') +
      '<span class="' + (isLive(g) ? 'gd' : 'dim') + '">' + (g.st === 'upcoming' ? g.when.split(' · ')[1] : statusLine(g)) + '</span>' +
      '<span class="sp">' + SPORT[g.sp] + '</span></span><span class="chev">' + IC.chev + '</span></button>';
  }

  const storyRow = (i) => {
    const s = D.stories[i];
    return '<button class="story" data-act="story:' + i + '"><span class="k">' + SPORT[s.sp].toUpperCase() + '</span>' +
      '<span class="h">' + s.h + '</span><span class="d">' + s.d + ', 2026</span></button>';
  };

  const apBtn = (round) => '<button class="ap' + (round ? ' round' : '') + (route !== 'phone' ? ' on' : '') + '" data-act="airplay" aria-label="AirPlay">' + IC.airplay + '</button>';
  const hint = () => '<div class="aphint">' + apBtn(true) + '<p>Watch here, or AirPlay the game to your TV. Scores and stats stay on your phone.</p></div>';
  const navBar = (left, title, right) => '<div class="nb"><div class="l">' + (left || '') + '</div><div class="t">' + (title || '') + '</div><div class="r">' + (right || '') + '</div></div>';
  const backBtn = (label) => '<button class="backbtn" data-act="back">' + IC.chev + '<span>' + label + '</span></button>';
  const sect = (title, body, foot, attrs) => '<section class="sect"' + (attrs || '') + '>' + (title ? '<h4>' + title + '</h4>' : '') +
    '<div class="group">' + body + '</div>' + (foot ? '<p class="foot">' + foot + '</p>' : '') + '</section>';

  // ---------- favorites ----------

  const fav = new Set(['mtech']);
  const isFav = (id) => {
    const g = D.games[id];
    return g.meet ? g.ent.some(([s]) => fav.has(s)) : fav.has(g.a) || fav.has(g.h);
  };
  const prioritized = (ids) => ids.filter(isFav).concat(ids.filter((k) => !isFav(k)));

  // ---------- Home ----------

  function heroCard(id) {
    const g = D.games[id];
    const side = (s) => '<span class="hside">' + badge(g[s], 58) + '<b>' + abbr(g[s]) + '</b><small>' + (s === 'a' ? g.ar : g.hr) + '</small></span>';
    return '<button class="heroc" data-act="game:' + id + '" style="background:linear-gradient(180deg,' + color(g.h) + 'd9,' + color(g.h) + '73,#0B1220)">' +
      '<span class="htag">' + (isLive(g) ? liveTag : '') + '<span>' + (g.pst || SPORT[g.sp]).toUpperCase() + '</span></span>' +
      '<span class="hmid">' + side('a') + '<span class="hsc"><span class="big">' + g.as + ' – ' + g.hs + '</span>' +
      '<span class="st gd">' + g.per + '</span></span>' + side('h') + '</span>' +
      '<span class="watchpill">' + IC.play + 'Watch Live</span></button>';
  }

  const hrow = (key, title, ids) => '<section class="hrow" data-row="' + key + '"><h3>' + title + '</h3><div class="track">' + ids.map(card).join('') + '</div></section>';

  function homePage() {
    return navBar(confBtn(), '<span class="lock"><img src="assets/mark.png" alt=""><span>Homestand<b>LIVE</b></span></span>', apBtn()) +
      '<div class="scroll"><div class="flow">' +
      '<div class="pad">' + heroCard(D.hero) + '</div>' +
      '<div class="pad"><button class="confline"' + (PICKS ? ' data-act="pick"' : ' tabindex="-1"') + '>' + CONF[conf].name.toUpperCase() + '</button></div>' +
      '<div class="pad">' + hint() + '</div>' +
      hrow('live', 'Live Now', D.live) +
      hrow('playoffs', D.playoffsTitle, D.playoffs) +
      hrow('upcoming', 'Upcoming', prioritized(D.upcoming)) +
      hrow('replays', 'Replays', D.replays) +
      '<section class="pad stories"><h3>Top Stories</h3>' + D.stories.map((_, i) => storyRow(i)).join('') + '</section>' +
      '</div></div>';
  }

  // ---------- Scores ----------

  let scoreFilter = 'all';

  function scoreList() {
    let h = '';
    for (const [day, ids] of D.days) {
      const shown = prioritized(ids.filter((k) => scoreFilter === 'all' || D.games[k].sp === scoreFilter));
      if (shown.length) h += sect(day, shown.map(gameRow).join(''), '', day === 'Today' ? ' data-day="today"' : '');
    }
    if (!h) {
      h = '<div class="pad"><p class="empty"><b>No ' + SPORT[scoreFilter] + ' this week.</b> ' +
        (SEASON_NOTE[scoreFilter] || '') + ' In the app, every game and meet from the conference calendar shows up here.</p></div>';
    }
    return h;
  }

  const chips = (kind, opts, sel) => '<div class="fchips">' + opts.map(([k, l]) =>
    '<button class="fchip' + (k === sel ? ' sel' : '') + '" data-act="' + kind + ':' + k + '">' + l + '</button>').join('') + '</div>';

  function scoresPage() {
    return navBar('', 'Scores', '') + '<div class="scroll"><h1 class="ltitle">Scores</h1>' +
      chips('sf', [['all', 'All sports']].concat(D.scoreSports.map((k) => [k, SPORT[k]])), scoreFilter) +
      '<div class="slist">' + scoreList() + '</div></div>';
  }

  // ---------- Standings ----------

  let standSport = 'fb';

  function standingsTable(sp) {
    const rows = D.standings[sp];
    if (!rows) {
      return '<p class="empty"><b>' + SPORT[sp] + '</b> ' + (SEASON_NOTE[sp] || '') +
        ' The app loads this table live from the conference site.</p>';
    }
    const divs = [...new Set(rows.map((r) => r[5] || ''))];
    const row = ([id, rank, conf, overall, clinched]) =>
      '<div class="strow">' + badge(id, 30) + (rank ? '<span class="rk">#' + rank + '</span>' : '') +
      '<span class="nm">' + name(id) + (clinched ? ' ✻' : '') + '</span>' + (fav.has(id) ? '<span class="fs">' + IC.starf + '</span>' : '') +
      '<span class="c1">' + conf + '</span><span class="c2">' + overall + '</span></div>';
    return '<div class="season">' + D.season[sp] + ' ' + SPORT[sp] + '</div>' +
      divs.map((d) => (d ? '<h4 class="div">' + d + ' Division</h4>' : '') +
        '<div class="sthead"><span>CONF</span><span>OVERALL</span></div>' +
        rows.filter((r) => (r[5] || '') === d).map(row).join('')).join('') +
      '<p class="stnote">' + (!rows.some((x) => x[4]) ? '' : divs.length > 1 ? '✻ clinched division · ' : '✻ regular-season champion · ') + 'rankings are NAIA national polls · sample standings</p>';
  }

  function standingsPage() {
    return navBar('', 'Standings', '') + '<div class="scroll"><h1 class="ltitle">Standings</h1>' +
      chips('st', D.standSports.map((k) => [k, SPORT[k]]), standSport) +
      '<div class="pad stbody">' + standingsTable(standSport) + '</div></div>';
  }

  // ---------- News ----------

  function newsPage() {
    return navBar('', 'News', '') + '<div class="scroll"><h1 class="ltitle">News</h1><div class="pad">' +
      D.stories.map((_, i) => storyRow(i)).join('') + '</div></div>';
  }

  function storyPage(i) {
    const s = D.stories[i];
    return navBar(backBtn(backLabel()), '', '') + '<div class="scroll"><article class="storyp">' +
      '<span class="k">' + SPORT[s.sp].toUpperCase() + '</span><h2>' + s.h + '</h2><span class="d">' + s.d + ', 2026</span>' +
      '<p>' + STORY_TEXT + '</p><button class="readmore" data-act="link:story">' + IC.safari + 'Read the full story</button></article></div>';
  }

  // ---------- My Teams ----------

  const schoolRow = (id) =>
    '<button class="schoolrow" data-act="fav:' + id + '" aria-pressed="' + fav.has(id) + '">' + badge(id, 34) +
    '<span class="sn"><b>' + name(id) + '</b><small>' + S[id][3] + ' · ' + S[id][4] + '</small></span>' +
    '<span class="star' + (fav.has(id) ? ' on' : '') + '">' + (fav.has(id) ? IC.starf : IC.star) + '</span></button>';

  function teamsPage() {
    const order = D.live.concat(D.upcoming);
    const coming = order.filter((k) => isFav(k)).slice(0, 8);
    return navBar('', 'My Teams', '') + '<div class="scroll"><h1 class="ltitle">My Teams</h1>' +
      (coming.length ? sect('Coming up', coming.map(gameRow).join('')) : '') +
      sect('Pick your teams · ' + CONF[conf].short, D.full.map(schoolRow).join('')) +
      sect(D.affiliateLabel, D.affiliates.map(schoolRow).join(''),
        'Your teams come first on Home and Scores. They’re saved on this device only.') +
      sect('About',
        '<div class="kv"><span>Data</span><span class="dim">Sample games</span></div>' +
        '<button class="kv" data-act="link:support"><span class="lnk">Support</span></button>' +
        '<button class="kv" data-act="link:privacy"><span class="lnk">Privacy Policy</span></button>' +
        '<p class="disc">' + DISCLAIMER + '</p>') +
      '</div>';
  }

  // ---------- Game page (iOS/Views/GameScreen.swift) ----------

  function doubleheader(id) {
    const g = D.games[id];
    const partner = { mbb: 'wbb', wbb: 'mbb' }[g.sp];
    if (!partner) return null;
    const night = g.when.split(' · ')[0];
    const other = Object.keys(D.games).find((k) => {
      const o = D.games[k];
      return k !== id && o.sp === partner && o.h === g.h && o.a === g.a && o.when.split(' · ')[0] === night;
    });
    if (!other) return null;
    return [id, other].sort((x) => (D.games[x].sp === 'wbb' ? -1 : 1));
  }

  function dhPicker(id) {
    const pair = doubleheader(id);
    if (!pair) return '';
    const label = (k) => {
      const g = D.games[k];
      const who = g.sp === 'wbb' ? 'Women’s' : 'Men’s';
      return who + ' · ' + (isLive(g) ? g.per.split(' · ')[0] : g.st === 'final' ? 'Final' : g.when.split(' · ')[1]);
    };
    return '<div class="seg" role="tablist" aria-label="Doubleheader">' + pair.map((k) =>
      '<button class="' + (k === id ? 'sel' : '') + '" role="tab" aria-selected="' + (k === id) + '" data-act="dh:' + k + '">' + label(k) + '</button>').join('') + '</div>';
  }

  function split(total, n, k) {
    if (n === 1) return [total];
    const out = [];
    let rem = total;
    for (let i = 0; i < n - 1; i++) {
      const v = Math.max(0, Math.round(total / n + (((i * 7 + k) % 5) - 2)));
      out.push(v);
      rem -= v;
    }
    out.push(Math.max(0, rem));
    return out;
  }

  function lineScore(g) {
    const labels = g.sp === 'vb' ? ['1', '2', '3', '4', '5'] : g.sp === 'mbb' || isSoccer(g.sp) ? ['1st', '2nd'] : ['1st', '2nd', '3rd', '4th'];
    const n = g.np || (g.sp === 'vb' ? 3 : labels.length);
    const A = g.la || split(g.as, n, 1);
    const H = g.lh || split(g.hs, n, 3);
    let x = '<div class="pnl"><h5>' + (g.sp === 'vb' ? 'Score by Set' : isSoccer(g.sp) ? 'Score by Half' : 'Score by Period') + '</h5><div class="ls" style="grid-template-columns:1fr repeat(' + n + ',34px) 42px"><span></span>' +
      labels.slice(0, n).map((l) => '<span class="hd">' + l + '</span>').join('') + '<span class="hd">T</span>';
    for (const [s, arr, t] of [[g.a, A, g.as], [g.h, H, g.hs]]) {
      x += '<span class="tn">' + badge(s, 24) + abbr(s) + '</span>' + arr.map((v) => '<span class="n">' + v + '</span>').join('') + '<span class="t">' + t + '</span>';
    }
    return x + '</div></div>';
  }

  function teamStats(g) {
    const rows = g.sp === 'fb' ? [
      ['Total yards', '312', '287', 312, 287], ['Passing', '188', '121', 188, 121], ['Rushing', '124', '166', 124, 166],
      ['First downs', '17', '15', 17, 15], ['Turnovers', '1', '2', 1, 2], ['Possession', '16:40', '14:32', 1000, 872]
    ] : g.sp === 'vb' ? [
      ['Kills', '38', '41', 38, 41], ['Hitting %', '.214', '.262', 214, 262], ['Aces', '4', '6', 4, 6],
      ['Blocks', '7', '5', 7, 5], ['Digs', '52', '47', 52, 47], ['Assists', '35', '38', 35, 38]
    ] : isSoccer(g.sp) ? [
      ['Shots', '11', '8', 11, 8], ['On goal', '5', '3', 5, 3], ['Corners', '6', '4', 6, 4],
      ['Saves', '2', '3', 2, 3], ['Fouls', '9', '12', 9, 12]
    ] : [
      ['Field goal %', '46.3', '47.7', 46.3, 47.7], ['3-pointers', '6-15', '5-13', 6, 5], ['Free throws', '7-9', '7-10', 7, 7],
      ['Rebounds', '20', '24', 20, 24], ['Assists', '11', '13', 11, 13], ['Turnovers', '9', '7', 9, 7]
    ];
    const bar = (v, max, lead, side) => '<span class="bar ' + side + '"><i style="width:' + Math.round((v / max) * 100) + '%;background:' +
      (lead ? '#F2B01E' : 'rgba(255,255,255,.45)') + '"></i></span>';
    let x = '<div class="pnl" data-panel="stats"><h5>Team Stats</h5><div class="tstat"><b>' + abbr(g.a) + '</b><span></span><b class="h">' + abbr(g.h) + '</b>';
    for (const [l, at, ht, av, hv] of rows) {
      const max = Math.max(av, hv) || 1;
      x += '<span class="v">' + at + '</span><span class="mid"><span class="lbl">' + l + '</span><span class="bars">' +
        bar(av, max, av >= hv, 'a') + bar(hv, max, hv >= av, 'h') + '</span></span><span class="v h">' + ht + '</span>';
    }
    return x + '</div></div>';
  }

  function recentPlays(g) {
    const m = /(\d+):(\d+)/.exec(g.per);
    const secs = m ? (+m[1]) * 60 + (+m[2]) : 300;
    const clock = (add) => { const t = secs + add; return Math.floor(t / 60) + ':' + String(t % 60).padStart(2, '0'); };
    if (g.sp === 'vb') {
      // Rally by rally: the running set score instead of a clock.
      const [ha, hh] = g.per.split(' · ')[1].split('-').map(Number);
      const rallies = [[ha, hh, g.h, 'Kill from the right side'], [ha, hh - 1, g.a, 'Service ace'], [ha - 1, hh - 1, g.h, 'Block'], [ha - 1, hh - 2, g.h, 'Attack error']];
      return '<div class="pnl"><h5>Recent Plays</h5><div class="plays">' + rallies.map(([x, y, s, txt]) =>
        '<div class="p"><span class="clk">' + x + '-' + y + '</span><span class="who">' + abbr(s) + '</span><span>' + txt + '</span></div>').join('') + '</div></div>';
    }
    const plays = g.sp === 'fb'
      ? [[0, g.a, 'Touchdown pass, 18 yards'], [38, g.h, 'Punt, 41 yards'], [71, g.a, 'Run for 7 yards'], [95, g.h, 'Incomplete pass on 3rd & 6']]
      : [[0, g.h, 'Jumper, good'], [28, g.a, '3-pointer, good'], [49, g.h, 'Defensive rebound'], [66, g.a, 'Foul on #23']];
    return '<div class="pnl"><h5>Recent Plays</h5><div class="plays">' + plays.map(([t, s, txt]) =>
      '<div class="p"><span class="clk">' + clock(t) + '</span><span class="who">' + abbr(s) + '</span><span>' + txt + '</span></div>').join('') + '</div></div>';
  }

  function gameInfo(g) {
    return '<div class="pnl"><h5>Game Info</h5><dl class="info">' +
      (g.pst ? '<dt>Event</dt><dd>' + g.pst + '</dd>' : '') +
      '<dt>When</dt><dd>' + g.when + '</dd><dt>Where</dt><dd>' + (g.where || S[g.h][4]) + '</dd>' +
      '<dt>Watch</dt><dd>' + (g.where ? 'NAIA Network' : name(g.h) + ' broadcast') + '</dd></dl></div>';
  }

  function scoreHeader(g) {
    const up = g.st === 'upcoming';
    const side = (s) => '<span class="hside">' + badge(g[s], 58) + '<b>' + name(g[s]) + '</b><small>' + (s === 'a' ? g.ar : g.hr) + '</small></span>';
    return '<div class="shead"><span class="htag">' + (isLive(g) ? liveTag : '') + '<span>' + (g.pst || SPORT[g.sp]).toUpperCase() + '</span></span>' +
      '<span class="hmid">' + side('a') + '<span class="hsc">' +
      (up ? '<span class="at">at</span>' : '<span class="big">' + g.as + ' – ' + g.hs + '</span>') +
      '<span class="st ' + (isLive(g) ? 'gd' : 'dim') + '">' + (up ? g.when.split(' · ')[0] : g.per) + '</span></span>' + side('h') + '</span></div>';
  }

  /** A meet page: the event, each conference team's finish, and a link to
   *  the full results (MeetHeader in iOS/Views/GameScreen.swift). */
  function meetPage(g) {
    const done = g.st === 'final';
    return navBar(backBtn(backLabel()), g.meet, '') +
      '<div class="scroll"><div class="shead mhead"><span class="htag"><span>' + (g.pst || SPORT[g.sp]).toUpperCase() + '</span></span>' +
      '<h2>' + g.meet + '</h2><span class="mwhen">' + (done ? 'Final · ' : '') + g.when.split(' · ')[0] + '</span></div>' +
      '<div class="pnl"><h5>' + (done ? 'Team Finishes' : 'Conference Teams Entered') + '</h5>' +
      g.ent.map(([id, r]) => '<div class="tline mrow">' + badge(id, 30) + '<span class="tn">' + name(id) + '</span><b class="' + (r ? '' : 'mnone') + '">' + (r || '—') + '</b></div>').join('') + '</div>' +
      '<div class="pnl"><h5>Meet Info</h5><dl class="info"><dt>Sport</dt><dd>' + SPORT[g.sp] + '</dd><dt>When</dt><dd>' + g.when + '</dd>' +
      '<dt>Where</dt><dd>' + g.where + '</dd><dt>Results</dt><dd>' + (done ? 'Full results open on the timing company’s site' : 'Posted after the meet') + '</dd></dl></div>' +
      '<p class="nt">Sample meet for this preview.</p></div>';
  }

  function gamePage(id) {
    const g = D.games[id];
    if (g.meet) return meetPage(g);
    return navBar(backBtn(backLabel()), abbr(g.a) + ' at ' + abbr(g.h), apBtn()) +
      '<div class="scroll"><div class="video"></div>' + dhPicker(id) + scoreHeader(g) +
      '<div class="pad">' + hint() + '</div>' +
      (g.st === 'upcoming'
        ? '<div class="pnl"><h5>Broadcast</h5><p class="dim small">The broadcast and live stats appear here once the game starts.</p></div>'
        : lineScore(g) + (isLive(g) ? recentPlays(g) : '') + teamStats(g)) +
      gameInfo(g) + '<p class="nt">Sample game for this preview.</p></div>';
  }

  // ---------- video + AirPlay ----------

  let route = 'phone';            // 'phone' | 'tv' | 'tv2'
  let tvName = 'Living Room TV';
  let playing = null;             // game id playing (on the phone or the TV)

  // Stock footage exists for football and basketball; other sports show a
  // broadcast placeholder rather than the wrong sport.
  const clipOf = (g) => (g.sp === 'fb' ? 'football' : g.sp === 'mbb' || g.sp === 'wbb' ? 'bball' : null);
  const shortClock = (g) => (isLive(g)
    ? g.sp === 'vb' ? g.per.split(' · ')[0].toUpperCase() : g.per.replace(' · ', ' ').replace('1st Half', '1H').replace('2nd Half', '2H').replace(/(\d)(st|nd|rd|th) Qtr/, 'Q$1')
    : 'FINAL');
  const bug = (g) => '<div class="vbug"><span style="background:' + color(g.a) + '">' + abbr(g.a) + ' ' + g.as + '</span>' +
    '<span style="background:' + color(g.h) + '">' + abbr(g.h) + ' ' + g.hs + '</span><span class="clk">' + shortClock(g) + '</span></div>';
  const clip = (g, cls) => (clipOf(g)
    ? '<video class="' + cls + '" src="assets/clip-' + clipOf(g) + '.mp4" poster="assets/clip-' + clipOf(g) + '.jpg" ' +
      'autoplay muted loop playsinline preload="auto" aria-hidden="true"></video>'
    : '<div class="' + cls + ' vph" style="background:linear-gradient(135deg,' + color(g.a) + ',' + color(g.h) + ')">' +
      '<span class="ic">' + sportIcon(g.sp) + '</span><small>' + SPORT[g.sp] + ' broadcast</small></div>');

  function videoHTML(id) {
    const g = D.games[id];
    if (playing === id && route !== 'phone') {
      return ['tv', '<div class="vtv">' + IC.airplay + '<b>Playing on ' + tvName + '</b><small>The game is on your TV. The score and stats stay here.</small></div>'];
    }
    if (playing === id) {
      return ['phone', clip(g, 'vclip') + '<div class="vshade"></div>' + bug(g) + '<div class="vctl">' + apBtn(true) + '</div>' +
        (isLive(g) ? '<span class="vlive">' + liveTag + '</span>' : '') + '<span class="vsample">' + (clipOf(g) ? 'Sample footage' : 'Sample broadcast') + '</span>'];
    }
    const up = g.st === 'upcoming';
    return ['poster', '<div class="poster" style="background:linear-gradient(135deg,' + color(g.a) + ',' + color(g.h) + ')">' +
      '<div class="marks">' + badge(g.a, 54) + '<span class="at">at</span>' + badge(g.h, 54) + '</div>' +
      (up ? '<span class="pwhen">Starts ' + statusLine(g) + '</span>'
        : '<button class="watchpill" data-act="watch:' + id + '">' + IC.play + (isLive(g) ? 'Watch Live' : 'Watch Replay') + '</button>') + '</div>'];
  }

  function renderVideo() {
    const top = topPage();
    const v = top && top.dataset.game && top.querySelector('.video');
    if (!v) return;
    const [key, html] = videoHTML(top.dataset.game);
    if (v.dataset.k !== key) { v.dataset.k = key; v.innerHTML = html; }
  }

  function renderTV() {
    if (!tvEl) return;
    const onTV = route !== 'phone';
    let key;
    let html;
    if (onTV && playing) {
      const g = D.games[playing];
      key = 'play:' + playing;
      html = clip(g, 'tvclip') + '<div class="vshade"></div>' + bug(g) +
        '<span class="tvchip">' + IC.airplay + 'AirPlay from iPhone</span><span class="vsample">' + (clipOf(g) ? 'Sample footage' : 'Sample broadcast') + '</span>';
    } else if (onTV) {
      key = 'ready';
      html = '<div class="tvidle on">' + IC.airplay + '<b>Connected to iPhone</b><small>Tap Watch on any game and it plays here.</small></div>';
    } else {
      key = 'off';
      html = '<div class="tvidle">' + IC.airplay + '<b>' + tvName + '</b><small>Tap AirPlay on the phone to send a game here.</small></div>';
    }
    if (tvLabel) tvLabel.textContent = tvName + (onTV ? (playing ? ' · playing from iPhone' : ' · connected') : '');
    if (tvBox) tvBox.classList.toggle('lit', onTV);
    if (tvEl.dataset.k !== key) { tvEl.dataset.k = key; tvEl.innerHTML = html; }
  }

  function syncAirPlay() {
    for (const b of stage.querySelectorAll('.ap')) b.classList.toggle('on', route !== 'phone');
    renderVideo();
    renderTV();
  }

  const ROUTES = [['phone', 'iPhone', 'This phone', IC.phone], ['tv', 'Living Room TV', 'Apple TV', IC.tvset], ['tv2', 'Bedroom TV', 'Smart TV with AirPlay', IC.tvset]];

  function openSheet() {
    $('#sheet').innerHTML = '<div class="grab"></div><h4>AirPlay</h4><p>Choose where the game plays</p>' + ROUTES.map(([k, l, sub, ic]) =>
      '<button class="route' + (route === k ? ' sel' : '') + '" data-act="route:' + k + '"><span class="ri">' + ic + '</span>' +
      '<span class="rn">' + l + '<small>' + sub + '</small></span><span class="chk">' + (route === k ? IC.check : '') + '</span></button>').join('');
    $('#sheet').classList.add('on');
    $('#dim').classList.add('on');
  }

  function closeSheet() {
    $('#sheet').classList.remove('on');
    $('#dim').classList.remove('on');
  }

  function setRoute(r) {
    route = r;
    if (r !== 'phone') tvName = r === 'tv2' ? 'Bedroom TV' : 'Living Room TV';
    closeSheet();
    syncAirPlay();
  }

  // ---------- shell ----------

  const TABS = [['home', 'Home'], ['scores', 'Scores'], ['standings', 'Standings'], ['news', 'News'], ['teams', 'My Teams']];
  const PAGES = { home: homePage, scores: scoresPage, standings: standingsPage, news: newsPage, teams: teamsPage };

  stage.innerHTML =
    '<div class="screens" id="screens">' + TABS.map(([t]) => '<div class="page root" data-tab="' + t + '" hidden></div>').join('') + '</div>' +
    '<div class="sbar" aria-hidden="true"><span class="time">7:42</span><span class="island"></span><span class="sicons">' + IC.signal + IC.wifi + IC.battery + '</span></div>' +
    '<nav class="tabbar" aria-label="App tabs">' + TABS.map(([t, l]) => '<button class="tab" data-act="tab:' + t + '">' + TAB_ICON[t] + '<span>' + l + '</span></button>').join('') + '</nav>' +
    '<div class="toast" id="toast" role="status"></div>' +
    '<div class="dim" id="dim" data-act="sheet-close"></div>' +
    '<div class="sheet" id="sheet" role="dialog" aria-label="AirPlay"></div>' +
    '<div class="homebar" aria-hidden="true"></div>' +
    '<div class="tapdot" id="tapdot" aria-hidden="true"></div>' +
    '<div class="picker" id="picker" role="dialog" aria-label="Choose your conference"></div>' +
    '<div class="splash" id="splash" aria-hidden="true"><div class="lk"><img src="assets/mark.png" alt=""></div></div>';

  const $ = (s) => stage.querySelector(s);
  const screensEl = $('#screens');
  const roots = {};
  for (const [t] of TABS) roots[t] = screensEl.querySelector('[data-tab="' + t + '"]');
  let tab = '';
  let stack = [];

  const topPage = () => (stack.length ? stack[stack.length - 1] : roots[tab]);
  const scrollOf = (p) => p.querySelector('.scroll');
  const TAB_TITLE = { home: 'Home', scores: 'Scores', standings: 'Standings', news: 'News', teams: 'My Teams' };
  const backLabel = () => (stack.length ? 'Back' : TAB_TITLE[tab]);

  function fit() {
    stage.style.transform = 'scale(' + screen.clientWidth / W + ')';
  }
  fit();
  if ('ResizeObserver' in window) new ResizeObserver(fit).observe(screen);
  else window.addEventListener('resize', fit);

  function offTop(e, anc) {
    let y = 0;
    while (e && e !== anc) { y += e.offsetTop; e = e.offsetParent; }
    return y;
  }

  function stopPlaying() {
    playing = null;
    renderTV();
  }

  function push(html, game) {
    const under = topPage();
    const p = document.createElement('div');
    p.className = 'page pushed';
    if (game) p.dataset.game = game;
    p.innerHTML = html;
    screensEl.appendChild(p);
    stack.push(p);
    void p.offsetWidth;
    p.classList.add('in');
    under.classList.add('under');
    return p;
  }

  function pop() {
    if (!stack.length) return;
    const p = stack.pop();
    if (p.dataset.game) stopPlaying();
    p.classList.remove('in');
    topPage().classList.remove('under');
    setTimeout(() => p.remove(), reduceMotion ? 0 : 380);
  }

  function clearStack() {
    for (const p of stack) p.remove();
    stack = [];
    for (const t in roots) roots[t].classList.remove('under');
    stopPlaying();
  }

  function setTab(t) {
    if (t === tab && !stack.length) {
      scrollOf(roots[t]).scrollTo({ top: 0, behavior: reduceMotion ? 'auto' : 'smooth' });
      return;
    }
    clearStack();
    if (t !== tab) {
      tab = t;
      roots[t].innerHTML = PAGES[t]();
      for (const k in roots) roots[k].hidden = k !== t;
      for (const b of stage.querySelectorAll('.tab')) b.classList.toggle('sel', b.dataset.act === 'tab:' + t);
      if (t === 'scores') {
        const sc = scrollOf(roots.scores);
        const today = sc.querySelector('[data-day="today"]');
        if (today) sc.scrollTop = offTop(today, sc) - 6;
      }
      syncTitle(scrollOf(roots[t]));
    }
  }

  function openGame(id) {
    playing = null;
    push(gamePage(id), id);
    renderVideo();
    renderTV();
  }

  function rerender(t) {
    const sc = scrollOf(roots[t]);
    const y = sc ? sc.scrollTop : 0;
    roots[t].innerHTML = PAGES[t]();
    scrollOf(roots[t]).scrollTop = y;
    syncTitle(scrollOf(roots[t]));
  }

  // iOS large titles: the small title in the bar appears once the big one scrolls away.
  function syncTitle(sc) {
    const page = sc && sc.closest('.page');
    if (page) page.classList.toggle('scrolled', sc.scrollTop > 36);
  }
  stage.addEventListener('scroll', (e) => {
    if (e.target.classList && e.target.classList.contains('scroll')) syncTitle(e.target);
  }, true);

  let toastTimer = 0;
  function toast(t) {
    const el = $('#toast');
    el.textContent = t;
    el.classList.add('on');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('on'), 2800);
  }

  const LINKS = {
    story: 'In the app, the full story opens on the school’s site.',
    support: 'In the app, this opens homestandlive.com/support.',
    privacy: 'In the app, this opens the privacy policy.'
  };

  function act(a) {
    const i = a.indexOf(':');
    const kind = i < 0 ? a : a.slice(0, i);
    const val = i < 0 ? '' : a.slice(i + 1);
    switch (kind) {
      case 'tab': setTab(val); break;
      case 'game': openGame(val); break;
      case 'story': push(storyPage(+val)); break;
      case 'back': pop(); break;
      case 'watch': playing = val; renderVideo(); renderTV(); break;
      case 'airplay': openSheet(); break;
      case 'sheet-close': closeSheet(); break;
      case 'route': setRoute(val); break;
      case 'dh': {
        const top = topPage();
        if (top.dataset.game === val) break;
        playing = null;
        top.dataset.game = val;
        const y = scrollOf(top).scrollTop;
        top.innerHTML = gamePage(val);
        scrollOf(top).scrollTop = y;
        renderVideo();
        renderTV();
        break;
      }
      case 'sf': scoreFilter = val; rerender('scores'); break;
      case 'st': standSport = val; rerender('standings'); break;
      case 'fav':
        if (fav.has(val)) fav.delete(val); else fav.add(val);
        rerender('teams');
        break;
      case 'link': toast(LINKS[val]); break;
      case 'pick': showPicker(); break;
      case 'wheel':
        if (val === wheelSel && CONF[val]) choose(val); else spinTo(val);
        break;
      case 'cfav':
        if (favConf.has(val)) favConf.delete(val); else favConf.add(val);
        renderPicker();
        break;
      case 'go': choose(val || wheelSel); break;
    }
  }

  // A mouse can't swipe, so click-and-drag scrolls the sideways rows (game
  // cards, filter chips) the way a finger would. A drag never counts as a tap.
  let drag = null;
  let swallowClick = false;
  stage.addEventListener('pointerdown', (e) => {
    if (e.pointerType !== 'mouse' || e.button !== 0) return;
    const el = e.target.closest('.track, .fchips');
    if (el) drag = { el, x: e.clientX, left: el.scrollLeft, moved: false };
  });
  window.addEventListener('pointermove', (e) => {
    if (!drag) return;
    const dx = (e.clientX - drag.x) / (stage.getBoundingClientRect().width / W);
    if (!drag.moved && Math.abs(dx) > 5) {
      drag.moved = true;
      drag.el.classList.add('dragging');
    }
    if (drag.moved) drag.el.scrollLeft = drag.left - dx;
  });
  window.addEventListener('pointerup', () => {
    if (!drag) return;
    if (drag.moved) {
      swallowClick = true;
      setTimeout(() => { swallowClick = false; }, 0);
      drag.el.classList.remove('dragging');
    }
    drag = null;
  });
  stage.addEventListener('dragstart', (e) => e.preventDefault());

  stage.addEventListener('click', (e) => {
    if (swallowClick) { e.stopPropagation(); swallowClick = false; return; }
    const t = e.target.closest('[data-act]');
    if (t && stage.contains(t)) act(t.dataset.act);
  });

  document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape' || !visible) return;
    const ae = document.activeElement;
    if (ae && ae !== document.body && !ae.closest('.demo')) return;
    if ($('#picker').classList.contains('on')) return;
    if ($('#sheet').classList.contains('on')) closeSheet();
    else pop();
  });

  // Anything the visitor does takes over from the tour.
  for (const ev of ['pointerdown', 'wheel', 'touchstart', 'keydown']) {
    screen.addEventListener(ev, (e) => { if (e.isTrusted) stopTour(); }, { passive: true });
  }

  // ---------- splash ----------

  // Same opening as the app: the home plate alone for two seconds, then a
  // bass boom as the camera zooms through it into Home (or the conference
  // selector, once the edition offers more than one conference).
  // Browsers only allow the sound after the visitor clicks, so the boom
  // plays when they start the tour.
  const splash = $('#splash');
  const boom = new Audio('assets/boom.mp3');
  boom.preload = 'auto';
  let soundOK = false;
  function showSplash() {
    splash.classList.add('instant');
    splash.classList.remove('gone', 'zoom', 'shown');
    void splash.offsetWidth;
    splash.classList.remove('instant');
    requestAnimationFrame(() => splash.classList.add('shown'));
  }
  function zoomSplash() {
    if (splash.classList.contains('gone')) return;
    if (soundOK) { boom.currentTime = 0; boom.play().catch(() => {}); }
    splash.classList.add('zoom');
    setTimeout(() => splash.classList.add('gone'), 750);
  }
  function hideSplash() { splash.classList.add('zoom', 'gone'); }

// ---------- conference selector (iOS/Views/ConferencePicker.swift) ----------

  // The launch zooms into this wheel: favorites on top for one tap, every
  // conference on the wheel. Tap a row to bring it to the middle; tap the
  // middle row (or Go) to open it.
  const ROW = 72;
  const WHEEL = EDITION.concat(['more']);
  const favConf = new Set();
  let wheelSel = 'frontier';

  const confBadge = (c, size) => '<span class="cbadge" style="width:' + size + 'px;height:' + size + 'px;font-size:' +
    Math.round(size * 0.3) + 'px;background:' + CONF[c].color + '">' + CONF[c].abbr + '</span>';
  const confBtn = () => (PICKS
    ? '<button class="confbtn" data-act="pick" aria-label="Switch conference, now ' + CONF[conf].short + '">' +
      confBadge(conf, 30) + IC.chevd + '</button>'
    : '<span class="confbtn" aria-label="' + CONF[conf].name + '">' + confBadge(conf, 30) + '</span>');

  function pickerHTML() {
    const favs = EDITION.filter((c) => favConf.has(c));
    const row = (c) => (c === 'more'
      ? '<div class="wrow more" data-c="more" data-act="wheel:more"><span>More NAIA conferences coming soon</span></div>'
      : '<div class="wrow" data-c="' + c + '" data-act="wheel:' + c + '">' + confBadge(c, 40) +
        '<span class="wn"><b>' + CONF[c].name + '</b><small>' + CONF[c].region + '</small></span>' +
        '<button class="wstar' + (favConf.has(c) ? ' on' : '') + '" data-act="cfav:' + c + '" aria-pressed="' + favConf.has(c) + '" aria-label="Favorite ' +
        CONF[c].short + '">' + (favConf.has(c) ? IC.starf : IC.star) + '</button></div>');
    return '<div class="pk"><img class="pkmark" src="assets/mark.png" alt=""><h2>Choose your conference</h2>' +
      '<p class="pksub">Spin the wheel or tap a favorite</p><h4>YOUR CONFERENCES</h4>' +
      (favs.length
        ? '<div class="favrow">' + favs.map((c) => '<button class="favchip" data-act="go:' + c + '">' + confBadge(c, 30) + '<b>' + CONF[c].short + '</b></button>').join('') + '</div>'
        : '<p class="favnone">Tap ☆ on a conference to keep it here.</p>') +
      '<div class="wheel"><div class="wband"></div><div class="wscroll">' + WHEEL.map(row).join('') + '</div></div>' +
      '<button class="gobtn" data-act="go"></button></div>';
  }

  const wheelEl = () => $('#picker .wscroll');

  function syncGo() {
    const go = $('#picker .gobtn');
    if (!go) return;
    const c = CONF[wheelSel];
    go.textContent = c ? 'Go to ' + c.short : 'More coming soon';
    go.disabled = !c;
  }

  // Rows tilt and fade with their distance from the middle, like a picker wheel.
  function tiltWheel() {
    const w = wheelEl();
    if (!w) return;
    const mid = w.scrollTop + w.clientHeight / 2;
    let best = wheelSel;
    let bestD = Infinity;
    for (const r of w.children) {
      const d = (r.offsetTop + ROW / 2 - mid) / ROW;
      r.style.transform = 'perspective(600px) rotateX(' + (-d * 22).toFixed(1) + 'deg) scale(' + (1 - Math.min(Math.abs(d) * 0.12, 0.35)).toFixed(3) + ')';
      r.style.opacity = (1 - Math.min(Math.abs(d) * 0.3, 0.75)).toFixed(2);
      if (Math.abs(d) < bestD) { bestD = Math.abs(d); best = r.dataset.c; }
    }
    if (best !== wheelSel) { wheelSel = best; syncGo(); }
  }

  function renderPicker() {
    const el = $('#picker');
    el.innerHTML = pickerHTML();
    const w = wheelEl();
    w.addEventListener('scroll', () => requestAnimationFrame(tiltWheel), { passive: true });
    w.scrollTop = WHEEL.indexOf(wheelSel) * ROW;
    tiltWheel();
    syncGo();
  }

  function spinTo(c) {
    const w = wheelEl();
    if (w) w.scrollTo({ top: WHEEL.indexOf(c) * ROW, behavior: reduceMotion ? 'auto' : 'smooth' });
  }

  function showPicker() {
    closeSheet();
    wheelSel = conf;
    renderPicker();
    $('#picker').classList.add('on');
  }

  function choose(c) {
    if (!CONF[c]) return;
    const changed = c !== conf;
    conf = c;
    D = DATA[c];
    wheelSel = c;
    if (changed || !tab) {
      scoreFilter = 'all';
      standSport = D.standSports[0];
      clearStack();
      tab = '';
      setTab('home');
    }
    $('#picker').classList.remove('on');
  }

  // ---------- guided tour ----------

  let tourId = 0;
  let touring = false;
  let userTookOver = false;
  const STOP = {};
  const dot = $('#tapdot');

  function say(t) {
    capEl.classList.add('fade');
    setTimeout(() => { capEl.textContent = t; capEl.classList.remove('fade'); }, 180);
  }

  function updateButton() {
    tourBtn.textContent = touring ? 'Stop tour' : (userTookOver || tourId ? 'Replay tour' : 'Start tour');
  }

  function stopTour() {
    userTookOver = true;
    hideSplash();
    if (!touring) return;
    touring = false;
    tourId++;
    dot.classList.remove('on');
    say('Your turn. Tap, scroll, and try AirPlay.');
    updateButton();
  }

  function reset() {
    closeSheet();
    clearStack();
    route = 'phone';
    tvName = 'Living Room TV';
    conf = 'frontier';
    D = DATA[conf];
    scoreFilter = 'all';
    standSport = D.standSports[0];
    fav.clear();
    fav.add('mtech');
    favConf.clear();
    tab = '';
    setTab('home');
    syncAirPlay();
    if (PICKS) showPicker();
  }

  async function runTour() {
    const id = ++tourId;
    touring = true;
    updateButton();
    reset();
    const alive = () => id === tourId;
    const wait = (ms) => new Promise((res, rej) => setTimeout(() => (alive() ? res() : rej(STOP)), ms));
    const smooth = (el, top) => el && el.scrollTo({ top: Math.max(0, top), behavior: 'smooth' });
    const q = (sel) => topPage().querySelector(sel);
    const tap = async (el, ms) => {
      if (!alive()) throw STOP;
      if (!el) { await wait(ms || 600); return; }
      const r = el.getBoundingClientRect();
      const sr = stage.getBoundingClientRect();
      const k = sr.width / W;
      dot.style.left = ((r.left + r.width / 2 - sr.left) / k) + 'px';
      dot.style.top = ((r.top + r.height / 2 - sr.top) / k) + 'px';
      dot.classList.add('on');
      await wait(330);
      dot.classList.remove('on');
      el.click();
      await wait(ms || 600);
    };
    try {
      showSplash();
      say('Opening HomestandLIVE on iPhone…');
      await wait(2000);
      zoomSplash();
      await wait(1000);
      if (PICKS) {
        const wrow = (c) => $('#picker .wrow[data-c="' + c + '"]');
        say('First, pick your conference. Spin the wheel through every conference we cover.');
        await wait(2400);
        await tap(wrow(EDITION[1]), 1500);
        say('Star the ones you follow and they sit on top, one tap away.');
        await tap($('#picker .wrow[data-c="' + EDITION[1] + '"] .wstar'), 1800);
        await tap(wrow('frontier'), 1300);
        say('Let’s start with the Frontier Conference.');
        await tap($('#picker .gobtn'), 1400);
      } else {
        say('Straight into the Frontier Conference.');
        await wait(1800);
      }
      say(D.heroLine);
      await wait(3800);
      const hs = scrollOf(roots.home);
      const rowEl = (k) => roots.home.querySelector('[data-row="' + k + '"]');
      say('Scroll down to Live Now. The football playoff game comes first, then basketball across the conference.');
      smooth(hs, offTop(rowEl('live'), hs) - 8);
      await wait(2400);
      rowEl('live').querySelector('.track').scrollTo({ left: 564, behavior: 'smooth' });
      await wait(2300);
      rowEl('live').querySelector('.track').scrollTo({ left: 0, behavior: 'smooth' });
      say('The playoffs get a row of their own.');
      smooth(hs, offTop(rowEl('playoffs'), hs) - 8);
      await wait(2800);
      say('Tap a game to open it. Here’s the quarterfinal.');
      smooth(hs, 0);
      await wait(1000);
      await tap(roots.home.querySelector('.heroc'), 1700);
      say('Every game has its own page: the broadcast, the live score and the stats.');
      await wait(2600);
      say('Tap Watch Live, and the game plays right on your phone.');
      await tap(q('.poster .watchpill'), 3400);
      say('Now the key part. Tap AirPlay…');
      await tap(q('.nb .ap'), 1500);
      say('…choose your TV…');
      await tap($('#sheet .route[data-act="route:tv"]'), 900);
      say('…and the game moves to the big screen. The score and stats stay on your phone.');
      await wait(3800);
      const gs = scrollOf(topPage());
      smooth(gs, offTop(q('.pnl'), gs) - 50);
      await wait(2400);
      smooth(gs, offTop(q('[data-panel="stats"]'), gs) - 50);
      await wait(2600);
      say('To bring it back, tap AirPlay and pick iPhone.');
      smooth(gs, 0);
      await wait(900);
      await tap(q('.nb .ap'), 1300);
      await tap($('#sheet .route[data-act="route:phone"]'), 2300);
      say('Tap Back to return to Home.');
      await tap(q('.backbtn'), 1500);
      say('Scores lists every game by day, across every sport.');
      await tap(stage.querySelector('.tab[data-act="tab:scores"]'), 1600);
      const ss = scrollOf(roots.scores);
      smooth(ss, ss.scrollTop + 300);
      await wait(2200);
      say('Standings for every sport are one tap away.');
      await tap(stage.querySelector('.tab[data-act="tab:standings"]'), 1500);
      await tap(roots.standings.querySelector('.fchip[data-act="st:mbb"]'), 2600);
      say('Star your teams in My Teams, and they come first on Home and Scores.');
      await tap(stage.querySelector('.tab[data-act="tab:teams"]'), 3200);
      await tap(stage.querySelector('.tab[data-act="tab:home"]'), 900);
      if (PICKS) {
        say('Switch conferences any time with the badge at the top left.');
        await tap(roots.home.querySelector('.confbtn'), 1700);
        say('Your starred conference is waiting on top.');
        await tap($('#picker .favchip'), 1500);
        say(D.heroLine);
        await wait(3400);
      } else {
        say('More NAIA conferences are coming next.');
        await wait(2600);
      }
      say('That’s the tour. Now it’s your turn: tap, scroll, and try AirPlay.');
    } catch (err) {
      if (err !== STOP) throw err;
      return;
    }
    touring = false;
    updateButton();
  }

  tourBtn.addEventListener('click', () => {
    soundOK = true;
    if (touring) stopTour();
    else runTour();
  });

  // ---------- start ----------

  reset();
  updateButton();
  if (reduceMotion) {
    hideSplash();
    say((PICKS ? 'Pick a conference, then tap' : 'Tap') + ' and scroll like you would on your phone. Or start the guided tour.');
  } else {
    say('Starting the guided tour…');
  }

  let visible = true;
  let started = false;
  if ('IntersectionObserver' in window) {
    new IntersectionObserver((entries) => {
      visible = entries[0].isIntersecting;
      if (visible && !started) {
        started = true;
        if (!reduceMotion) setTimeout(() => { if (!userTookOver) runTour(); }, 700);
      }
    }, { threshold: 0.35 }).observe(screen);
  } else if (!reduceMotion) {
    setTimeout(runTour, 700);
  }
})();
