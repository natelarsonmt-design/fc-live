/* HomestandLIVE Apple TV preview.
   Renders the app's home screen into a 1920x1080 stage, moves focus the way
   tvOS does (by geometry, in focus sections), and drives it from an
   on-screen Siri Remote, the keyboard, clicks, or a guided tour. */
(function () {
  'use strict';

  const stage = document.getElementById('stage');
  const screen = document.getElementById('screen');
  const capEl = document.getElementById('caption');
  const tourBtn = document.getElementById('tourBtn');
  const pad = document.getElementById('pad');
  const swipe = document.getElementById('swipe');
  if (!stage || !screen) return;

  const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;

  // ---------- sample data (illustration only) ----------

  const S = {
    carroll: ['Carroll', 'CARR', '#5E2129'],
    mtech: ['Montana Tech', 'MTECH', '#1E5945'],
    cofi: ['College of Idaho', 'C of I', '#4B2E83'],
    eou: ['Eastern Oregon', 'EOU', '#00335B'],
    rocky: ['Rocky Mountain', 'RMC', '#006341'],
    umw: ['Montana Western', 'UMW', '#A6192E'],
    msun: ['MSU-Northern', 'MSUN', '#6A1F44'],
    uprov: ['Providence', 'UP', '#6B1F2A'],
    sou: ['Southern Oregon', 'SOU', '#9D2235'],
    dsu: ['Dickinson State', 'DSU', '#003A70'],
    bell: ['Bellevue', 'BELL', '#46166B'],
    acu: ['Arizona Christian', 'ACU', '#8B0E04'],
    simp: ['Simpson', 'SIMP', '#A6192E']
  };
  const SPORT = { fb: 'Football', mbb: "Men's Basketball", wbb: "Women's Basketball", vb: 'Volleyball' };

  const GAMES = {
    f1: { sp: 'fb', a: 'sou', h: 'umw', as: 21, hs: 17, st: 'live', per: '3rd Qtr · 6:12', np: 3, la: [7, 7, 7], lh: [3, 14, 0], ar: '9-2', hr: '8-3', when: 'Thursday, Dec 3 · 5:00 PM' },
    f2: { sp: 'fb', a: 'cofi', h: 'rocky', as: 10, hs: 14, st: 'live', per: '2nd Qtr · 1:48', np: 2, la: [3, 7], lh: [7, 7], ar: '7-4', hr: '9-2', when: 'Thursday, Dec 3 · 6:00 PM' },
    g1: { sp: 'mbb', a: 'carroll', h: 'mtech', as: 51, hs: 54, st: 'live', per: '2nd Half · 8:42', np: 2, la: [30, 21], lh: [28, 26], ar: '6-2', hr: '7-1', when: 'Thursday, Dec 3 · 7:30 PM' },
    g2: { sp: 'wbb', a: 'uprov', h: 'rocky', as: 38, hs: 41, st: 'live', per: '3rd Qtr · 4:15', np: 3, ar: '5-3', hr: '6-2', when: 'Thursday, Dec 3 · 6:00 PM' },
    g3: { sp: 'mbb', a: 'msun', h: 'umw', as: 29, hs: 33, st: 'live', per: '1st Half · 2:30', np: 1, ar: '3-5', hr: '5-3', when: 'Thursday, Dec 3 · 7:00 PM' },
    u1: { sp: 'wbb', a: 'eou', h: 'cofi', st: 'upcoming', ar: '4-4', hr: '7-2', when: 'Fri, Dec 4 · 5:30 PM' },
    u2: { sp: 'mbb', a: 'sou', h: 'eou', st: 'upcoming', ar: '5-4', hr: '4-5', when: 'Fri, Dec 4 · 7:30 PM' },
    u3: { sp: 'wbb', a: 'mtech', h: 'carroll', st: 'upcoming', ar: '6-3', hr: '8-1', when: 'Sat, Dec 5 · 1:00 PM' },
    u4: { sp: 'mbb', a: 'rocky', h: 'uprov', st: 'upcoming', ar: '5-3', hr: '4-4', when: 'Sat, Dec 5 · 3:00 PM' },
    u5: { sp: 'wbb', a: 'umw', h: 'msun', st: 'upcoming', ar: '5-4', hr: '2-7', when: 'Sat, Dec 5 · 5:00 PM' },
    u6: { sp: 'mbb', a: 'cofi', h: 'sou', st: 'upcoming', ar: '7-2', hr: '5-4', when: 'Sat, Dec 5 · 7:00 PM' },
    d1: { sp: 'wbb', a: 'carroll', h: 'mtech', as: 70, hs: 63, st: 'final', per: 'Final · Tonight', np: 4, la: [18, 15, 20, 17], lh: [14, 19, 12, 18], ar: '10-2', hr: '8-2', when: 'Thursday, Dec 3 · 5:30 PM' },
    r1: { sp: 'mbb', a: 'dsu', h: 'bell', as: 68, hs: 72, st: 'final', per: 'Final · Dec 2', ar: '3-6', hr: '5-4', when: 'Wednesday, Dec 2' },
    r2: { sp: 'wbb', a: 'carroll', h: 'umw', as: 61, hs: 57, st: 'final', per: 'Final · Dec 2', ar: '8-1', hr: '5-4', when: 'Wednesday, Dec 2' },
    r3: { sp: 'mbb', a: 'eou', h: 'rocky', as: 80, hs: 77, st: 'final', per: 'Final · Nov 29', ar: '4-5', hr: '5-3', when: 'Saturday, Nov 29' },
    r4: { sp: 'wbb', a: 'sou', h: 'cofi', as: 64, hs: 70, st: 'final', per: 'Final · Nov 29', ar: '4-4', hr: '7-2', when: 'Saturday, Nov 29' }
  };
  const LIVE = ['f1', 'f2', 'g1', 'g2', 'g3'];
  const UPCOMING = ['u1', 'u2', 'u3', 'u4', 'u5', 'u6'];
  const REPLAYS = ['d1', 'r1', 'r2', 'r3', 'r4'];
  const STORIES = [
    { sp: 'mbb', d: 'Dec 3', h: 'Weekend preview: five conference matchups to watch', s: 'Sample story. In the app, headlines come from the conference and school sites.' },
    { sp: 'wbb', d: 'Dec 2', h: 'Players of the Week named for women’s basketball', s: 'Sample story. In the app, headlines come from the conference and school sites.' },
    { sp: 'mbb', d: 'Dec 1', h: 'Standings tighten as conference play heats up', s: 'Sample story. In the app, headlines come from the conference and school sites.' },
    { sp: 'wbb', d: 'Nov 30', h: 'Road-trip recap: a big weekend in the Frontier', s: 'Sample story. In the app, headlines come from the conference and school sites.' }
  ];

  const STANDINGS = {
    fb: [['rocky', 8, '8-1', '9-2', true], ['sou', 12, '8-1', '9-2'], ['umw', 0, '7-2', '8-3'], ['mtech', 0, '6-3', '7-3'],
      ['cofi', 0, '6-3', '7-4'], ['carroll', 0, '5-4', '6-4'], ['eou', 0, '4-5', '5-5'], ['acu', 0, '2-7', '3-7'], ['simp', 0, '0-9', '1-9']],
    mbb: [['mtech', 6, '2-0', '7-1'], ['umw', 0, '2-0', '5-3'], ['cofi', 0, '1-0', '7-2'], ['carroll', 14, '1-1', '6-2'],
      ['rocky', 0, '1-1', '5-3'], ['sou', 0, '1-1', '5-4'], ['eou', 0, '1-1', '4-5'], ['uprov', 0, '0-1', '4-4'], ['msun', 0, '0-2', '3-5']],
    wbb: [['carroll', 11, '2-0', '10-2'], ['uprov', 19, '2-0', '5-3'], ['cofi', 0, '1-0', '7-2'], ['mtech', 6, '1-1', '8-2'],
      ['rocky', 0, '1-1', '6-2'], ['umw', 0, '1-1', '5-4'], ['eou', 0, '1-1', '4-4'], ['sou', 0, '0-1', '4-4'], ['msun', 0, '0-2', '2-7']],
    vb: [['carroll', 0, '16-2', '18-6', true], ['uprov', 0, '14-4', '14-9'], ['cofi', 0, '13-5', '19-8'], ['eou', 0, '11-7', '15-12'],
      ['umw', 0, '9-9', '13-14'], ['rocky', 0, '7-11', '10-16'], ['mtech', 0, '6-12', '9-17'], ['sou', 0, '4-14', '7-19'], ['msun', 0, '1-17', '3-22']]
  };
  const SEASON = { fb: '2026', mbb: '2026-27', wbb: '2026-27', vb: '2026' };

  // ---------- icons ----------

  const P = (d) => '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">' + d + '</svg>';
  const IC = {
    search: P('<circle cx="11" cy="11" r="7"/><path d="m20 20-3.5-3.5"/>'),
    home: P('<path d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z" fill="currentColor"/>'),
    scores: P('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M12 5v14"/><circle cx="12" cy="12" r="2.5"/>'),
    standings: P('<path d="M10 6h11M10 12h11M10 18h11M4 4.5h1.5V8M4 8h3M4 15.5c0-1 1-1.5 1.7-1.5S7 14.6 7 15.3c0 1.2-3 1.7-3 3.2h3"/>'),
    news: P('<path d="M4 4h13v16H6a2 2 0 0 1-2-2z"/><path d="M17 8h3v10a2 2 0 0 1-2 2M8 8h5M8 12h5M8 16h3"/>'),
    football: P('<path d="M4.5 19.5c-1.5-5 1-11 6-13.5 3-1.5 6.5-1.8 9-1 1.5 5-1 11-6 13.5-3 1.5-6.5 1.8-9 1z"/><path d="m9 15 6-6M10.5 11.5l2 2M12.5 9.5l2 2"/>'),
    basketball: P('<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3v18M5.6 5.6a9 9 0 0 1 0 12.8M18.4 5.6a9 9 0 0 0 0 12.8"/>'),
    volleyball: P('<circle cx="12" cy="12" r="9"/><path d="M12 3c0 5 3 8 8.5 8.5M12 12c-4.5 2-6.5 5-6.8 7.6M12 12C7 11.5 4.5 9 3.6 6.5"/>'),
    baseball: P('<circle cx="12" cy="12" r="9"/><path d="M6.2 5.2c2.2 4 2.2 9.6 0 13.6M17.8 5.2c-2.2 4-2.2 9.6 0 13.6"/>'),
    gear: P('<circle cx="12" cy="12" r="3.2"/><path d="M12 2.5v3M12 18.5v3M2.5 12h3M18.5 12h3M5.3 5.3l2.1 2.1M16.6 16.6l2.1 2.1M5.3 18.7l2.1-2.1M16.6 7.4l2.1-2.1"/>'),
    play: '<svg viewBox="0 0 24 24"><path d="M7 4.5v15l12.5-7.5z" fill="currentColor"/></svg>',
    playc: '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="currentColor"/><path d="M10 8v8l6-4z" fill="#0B1220"/></svg>',
    split: '<svg viewBox="0 0 24 24"><rect x="2.5" y="5" width="8.5" height="14" rx="2" fill="currentColor"/><rect x="13" y="5" width="8.5" height="14" rx="2" fill="currentColor"/></svg>',
    chart: '<svg viewBox="0 0 24 24"><path d="M4 20v-9h4v9zM10 20V4h4v16zM16 20v-6h4v6z" fill="currentColor"/></svg>'
  };

  // ---------- building blocks ----------

  function badge(id, size, extra) {
    const [, ab, c] = S[id];
    return '<span class="badge" style="width:' + size + 'px;height:' + size + 'px;font-size:' + Math.round(size * 0.27) +
      'px;padding:0 ' + Math.round(size * 0.1) + 'px;border-width:' + Math.max(1, size / 36).toFixed(1) +
      'px;background:linear-gradient(135deg,' + c + ',' + c + 'a6);' + (extra || '') + '">' + ab.slice(0, 4) + '</span>';
  }
  const name = (id) => S[id][0];
  const abbr = (id) => S[id][1];
  const sportIcon = (sp) => (sp === 'fb' ? IC.football : IC.basketball);

  function card(id) {
    const g = GAMES[id];
    const scored = g.st !== 'upcoming';
    const line = (s, sc, rec) =>
      '<div class="tl">' + badge(s, 56) + '<div><div class="ab">' + abbr(s) + '</div>' +
      (rec ? '<div class="rec">' + rec + '</div>' : '') + '</div>' +
      (scored ? '<div class="sc">' + sc + '</div>' : '') + '</div>';
    const foot = scored ? g.per : g.when;
    return '<div class="card" data-f data-act="game:' + id + '">' +
      '<div class="art" style="background:linear-gradient(135deg,' + S[g.a][2] + ',' + S[g.h][2] + ')">' +
      '<div class="shade"></div>' +
      (g.st === 'live' ? '<div class="corner"><span class="lb sm">LIVE</span></div>' : '') +
      line(g.a, g.as, g.ar) + '<div class="vs">' + (scored ? '–' : 'VS') + '</div>' + line(g.h, g.hs, g.hr) +
      '</div><div class="foot"><span class="sp">' + sportIcon(g.sp) + '</span>' + foot +
      (scored ? '<span class="pl">' + IC.playc + '</span>' : '') + '</div></div>';
  }

  function hero(id) {
    const g = GAMES[id];
    const hc = S[g.h][2];
    return '<div class="hero" style="background:linear-gradient(180deg,' + hc + 'd9,' + hc + '73,#0B1220)">' +
      '<div class="marks">' + badge(g.a, 220, 'opacity:.35') + badge(g.h, 280, 'opacity:.4') + '</div>' +
      '<div class="info">' +
      '<span class="lb">LIVE</span>' +
      '<div><div class="t-line">' + name(g.a).toUpperCase() + '</div>' +
      '<div class="t-line"><span class="t-at">@</span>' + name(g.h).toUpperCase() + '</div></div>' +
      '<div class="meta"><span>' + SPORT[g.sp] + '</span><i></i><span>' + g.when + '</span></div>' +
      '<div class="scoreline"><span><span class="ab">' + abbr(g.a) + '</span><span class="sc">' + g.as + '</span></span>' +
      '<span class="per">' + g.per + '</span>' +
      '<span><span class="ab">' + abbr(g.h) + '</span><span class="sc">' + g.hs + '</span></span></div>' +
      '<div class="actions"><div class="tvbtn" data-f data-act="watch:' + id + '">' + IC.play + ' Watch Live</div>' +
      '<div class="tvbtn plain" data-f data-act="game:' + id + '">Game Details</div></div>' +
      '</div></div>';
  }

  const row = (title, ids, color) =>
    '<section class="row"><h3' + (color ? ' style="color:' + color + '"' : '') + '>' + title + '</h3>' +
    '<div class="track">' + ids.map(card).join('') + '</div></section>';

  const newsCard = (s) =>
    '<div class="news" data-f data-act="story"><div class="top"><span class="sp">' + sportIcon(s.sp) + '</span>' +
    SPORT[s.sp].toUpperCase() + '<span class="d">' + s.d + '</span></div>' +
    '<div class="h">' + s.h + '</div><div class="s">' + s.s + '</div></div>';

  function scoreRow(id) {
    const g = GAMES[id];
    const scored = g.st !== 'upcoming';
    const fin = g.st === 'final';
    const tm = (s, v, lose) =>
      '<div class="tm' + (lose ? ' lose' : '') + '">' + badge(s, 44) + '<span>' + name(s) + '</span>' +
      (scored ? '<span class="sc">' + v + '</span>' : '') + '</div>';
    const status = g.st === 'live' ? g.per : fin ? 'Final' : g.when.split(' · ')[1];
    return '<div class="srow" data-f data-act="game:' + id + '"><span class="sp">' + sportIcon(g.sp) + '</span>' +
      '<div class="teams">' + tm(g.a, g.as, fin && g.as < g.hs) + tm(g.h, g.hs, fin && g.hs < g.as) + '</div>' +
      '<div class="st' + (g.st === 'live' ? ' live' : '') + '">' + status + '</div></div>';
  }

  function scoresPane() {
    const sec = (t, ids, cls) => '<h4' + (cls ? ' class="' + cls + '"' : '') + '>' + t + '</h4>' + ids.map(scoreRow).join('');
    return '<div class="scores">' +
      sec('Live', LIVE, 'live') +
      sec('Friday, Dec 4', ['u1', 'u2']) +
      sec('Saturday, Dec 5', ['u3', 'u4', 'u5', 'u6']) +
      sec('Final', REPLAYS) + '</div>';
  }

  const SIDE = [
    ['nav:search', 'search', 'Search'],
    ['nav:home', 'home', 'Home'],
    ['nav:scores', 'scores', 'Scores'],
    ['nav:standings', 'standings', 'Standings'],
    ['nav:news', 'news', 'News'],
    ['Sports'],
    ['nav:football', 'football', 'Football'],
    ['nav:mbb', 'basketball', "Men's Basketball"],
    ['nav:wbb', 'basketball', "Women's Basketball"],
    ['nav:volleyball', 'volleyball', 'Volleyball'],
    ['nav:baseball', 'baseball', 'Baseball'],
    ['nav:softball', 'baseball', 'Softball'],
    ['Schools'],
    ['school', 'carroll'], ['school', 'cofi'], ['school', 'eou'], ['school', 'mtech'], ['school', 'umw'],
    ['school', 'msun'], ['school', 'uprov'], ['school', 'rocky'], ['school', 'sou'],
    [''],
    ['nav:settings', 'gear', 'Settings']
  ];

  function sidebar() {
    let h = '<div class="side-head"><img src="assets/mark.png" alt=""><span class="wm">Homestand<b>LIVE</b></span></div>';
    for (const it of SIDE) {
      if (it.length === 1) {
        h += '<div class="ssec"><span>' + it[0].toUpperCase() + '</span></div>';
      } else if (it[0] === 'school') {
        h += '<div class="sitem school" data-f data-sec="side" data-act="nav:school-' + it[1] + '" data-label="' + name(it[1]) + '">' +
          '<span class="ic">' + badge(it[1], 44) + '</span><span class="lbl">' + name(it[1]) + '</span></div>';
      } else {
        h += '<div class="sitem" data-f data-sec="side" data-act="' + it[0] + '" data-label="' + it[2] + '">' +
          '<span class="ic">' + IC[it[1]] + '</span><span class="lbl">' + it[2] + '</span></div>';
      }
    }
    return h;
  }

  // ---------- standings ----------

  function standingsTable(sp) {
    const rows = STANDINGS[sp].map(([id, rank, conf, overall, clinched]) =>
      '<div class="strow" data-f data-act="none">' + badge(id, 48) +
      '<span class="rk">' + (rank ? '#' + rank : '') + '</span>' +
      '<span class="nm">' + name(id) + (clinched ? '  ✻' : '') + '</span>' +
      '<span class="rec">' + conf + '</span><span class="rec">' + overall + '</span></div>').join('');
    return '<div class="season">' + SEASON[sp] + ' ' + SPORT[sp] + '</div>' +
      '<div class="sthead"><span>CONF</span><span>OVERALL</span></div>' + rows +
      '<div class="stnote">✻ clinched · rankings are NAIA national polls · sample standings</div>';
  }

  function standingsPane() {
    return '<div class="stand"><h2>Conference Standings</h2><div class="spills">' +
      ['fb', 'mbb', 'wbb', 'vb'].map((sp, i) => '<div class="pill' + (i === 0 ? ' sel' : '') + '" data-f data-act="st:' + sp + '">' + SPORT[sp] + '</div>').join('') +
      '</div><div class="stbody">' + standingsTable('fb') + '</div></div>';
  }

  // ---------- doubleheaders ----------
  // Women's and men's basketball, same two schools, same gym, same night.

  function doubleheader(id) {
    const g = GAMES[id];
    const partner = { mbb: 'wbb', wbb: 'mbb' }[g.sp];
    if (!partner) return null;
    const night = g.when.split(' · ')[0];
    const other = Object.keys(GAMES).find((k) => {
      const o = GAMES[k];
      return k !== id && o.sp === partner && o.h === g.h && o.a === g.a && o.when.split(' · ')[0] === night;
    });
    if (!other) return null;
    return [id, other].sort((x) => (GAMES[x].sp === 'wbb' ? -1 : 1));
  }

  function dhToggle(id) {
    const pair = doubleheader(id);
    if (!pair) return '';
    const label = (k) => {
      const g = GAMES[k];
      const who = g.sp === 'wbb' ? 'Women’s' : 'Men’s';
      if (g.st === 'live') return '<i class="dot"></i>' + who + ' · ' + g.per;
      if (g.st === 'final') return who + ' · Final';
      return who + ' · ' + g.when.split(' · ')[1];
    };
    return '<div class="dh"><span class="k">' + IC.split + 'DOUBLEHEADER</span>' +
      pair.map((k) => '<div class="pill' + (k === id ? ' sel' : '') + '" data-f data-act="dh:' + k + '">' + label(k) + '</div>').join('') +
      '</div>';
  }

  // ---------- detail + player ----------

  function split(total, n, k) {
    if (n === 1) return [total];
    const out = [];
    let rem = total;
    for (let i = 0; i < n - 1; i++) {
      const v = Math.round(total / n + (((i * 7 + k) % 5) - 2));
      out.push(v);
      rem -= v;
    }
    out.push(rem);
    return out;
  }

  function lineScore(g) {
    const labels = g.sp === 'mbb' ? ['1st', '2nd'] : ['1st', '2nd', '3rd', '4th'];
    const n = g.np || labels.length;
    const A = g.la || split(g.as, n, 1);
    const H = g.lh || split(g.hs, n, 3);
    let x = '<div class="panel-tv" data-f data-act="none"><h5>Score by Period</h5>' +
      '<div class="ls" style="grid-template-columns:300px repeat(' + n + ',110px) 120px"><div></div>' +
      labels.slice(0, n).map((l) => '<div class="hd">' + l + '</div>').join('') + '<div class="hd">T</div>';
    for (const [s, arr, t] of [[g.a, A, g.as], [g.h, H, g.hs]]) {
      x += '<div class="tn">' + badge(s, 40) + abbr(s) + '</div>' +
        arr.map((v) => '<div class="n">' + v + '</div>').join('') + '<div class="t">' + t + '</div>';
    }
    return x + '</div></div>';
  }

  function recentPlays(g) {
    const m = /(\d+):(\d+)/.exec(g.per);
    let secs = m ? (+m[1]) * 60 + (+m[2]) : 300;
    const clock = (add) => {
      const t = secs + add;
      return Math.floor(t / 60) + ':' + String(t % 60).padStart(2, '0');
    };
    const plays = g.sp === 'fb' ? [
      [0, g.a, 'Touchdown pass, 18 yards'],
      [38, g.h, 'Punt, 41 yards'],
      [71, g.a, 'Run for 7 yards'],
      [95, g.h, 'Incomplete pass on 3rd & 6']
    ] : [
      [0, g.h, 'Jumper — good'],
      [28, g.a, '3-pointer — good'],
      [49, g.h, 'Defensive rebound'],
      [66, g.a, 'Foul on #23']
    ];
    return '<div class="panel-tv" data-f data-act="none"><h5>Recent Plays</h5><div class="plays">' +
      plays.map(([t, s, txt]) => '<div class="p"><span class="clk">' + clock(t) + '</span><span class="who">' + abbr(s) + '</span><span>' + txt + '</span></div>').join('') +
      '</div></div>';
  }

  function teamStats(g) {
    const rows = g.sp === 'fb' ? [
      ['Total yards', '312', '287', 312, 287],
      ['Passing', '188', '121', 188, 121],
      ['Rushing', '124', '166', 124, 166],
      ['First downs', '17', '15', 17, 15],
      ['Turnovers', '1', '2', 1, 2],
      ['Possession', '16:40', '14:32', 1000, 872]
    ] : [
      ['Field goal %', '46.3', '47.7', 46.3, 47.7],
      ['3-pointers', '6-15', '5-13', 6, 5],
      ['Free throws', '7-9', '7-10', 7, 7],
      ['Rebounds', '20', '24', 20, 24],
      ['Assists', '11', '13', 11, 13],
      ['Turnovers', '9', '7', 9, 7]
    ];
    const bar = (v, max, lead, side) =>
      '<div class="bar ' + side + '"><i style="width:' + Math.round((v / max) * 100) + '%;background:' + (lead ? '#F2B01E' : 'rgba(255,255,255,.5)') + '"></i></div>';
    let x = '<div class="panel-tv" data-f data-act="none"><h5>Team Stats</h5><div class="ts">' +
      '<div class="r"><div class="v">' + abbr(g.a) + '</div><div></div><div></div><div></div><div class="v h">' + abbr(g.h) + '</div></div>';
    for (const [l, at, ht, av, hv] of rows) {
      const max = Math.max(av, hv) || 1;
      x += '<div class="r"><div class="v">' + at + '</div>' + bar(av, max, av >= hv, 'a') +
        '<div class="lbl">' + l + '</div>' + bar(hv, max, hv >= av, 'h') + '<div class="v h">' + ht + '</div></div>';
    }
    return x + '</div></div>';
  }

  function detail(id) {
    const g = GAMES[id];
    const hc = S[g.h][2];
    const live = g.st === 'live';
    const up = g.st === 'upcoming';
    const team = (s, sc, rec) =>
      '<div class="d-team">' + badge(s, 150) + '<div class="nm">' + name(s) + '</div>' +
      (rec ? '<div class="rec">' + rec + '</div>' : '') + (up ? '' : '<div class="sc">' + sc + '</div>') + '</div>';
    const mid = up
      ? '<div class="p">' + g.when.split(' · ')[0] + '</div><div class="tm">' + g.when.split(' · ')[1] + '</div>'
      : '<div class="p' + (live ? ' live' : '') + '">' + (live ? g.per : 'FINAL') + '</div>' + (live ? '<div class="u">Updating live</div>' : '');
    const tag = live ? '<span class="lb">LIVE</span>' : '<span class="k">' + (up ? 'UPCOMING' : 'FINAL') + '</span>';
    let h = '<div style="position:absolute;inset:0;background:linear-gradient(180deg,' + hc + 'd9,' + hc + '73,#0B1220 75%)"></div>' +
      '<div class="scroller" id="detailScroll">' + dhToggle(id) + '<div class="d-tag">' + tag + '<span>' + SPORT[g.sp] + '</span></div>' +
      '<div class="d-match">' + team(g.a, g.as, g.ar) + '<div class="d-mid">' + mid + '</div>' + team(g.h, g.hs, g.hr) + '</div>';
    if (up) {
      h += '<div class="panel-tv" data-f data-act="none"><h5>Game Info</h5><div class="d-note" style="font-size:24px;line-height:1.5">' +
        'Tip-off ' + g.when + '.<br>The broadcast and live stats appear here once the game starts.</div></div>';
    } else {
      h += '<div class="d-actions"><div class="tvbtn' + (live ? '' : ' gold') + '" data-f data-act="watch:' + id + '">' + IC.play + ' ' +
        (live ? 'Watch Live' : 'Watch Replay') + '</div><span class="stat">' + IC.chart + ' ' + (live ? 'Live stats' : 'Stats') + '</span></div>' +
        lineScore(g) + (live ? recentPlays(g) : '') + teamStats(g);
    }
    return h + '<div class="d-note">Sample game for this preview.</div></div>';
  }

  function player(id) {
    const g = GAMES[id];
    const live = g.st === 'live';
    const short = live ? g.per.replace('2nd Half', '2H').replace('1st Half', '1H').replace('3rd Qtr', 'Q3') : 'FINAL';
    // Sample footage (free Pexels clips, no team branding), looped and muted.
    const clip = g.sp === 'fb' ? 'football' : 'bball';
    return '<div class="court' + (g.sp === 'fb' ? ' fb' : '') + '"></div>' +
      '<video class="clip" src="assets/clip-' + clip + '.mp4" poster="assets/clip-' + clip + '.jpg" ' +
        'autoplay muted loop playsinline preload="auto" aria-hidden="true"></video>' +
      '<div class="shade"></div>' +
      '<div class="bug"><span style="background:' + S[g.a][2] + '">' + abbr(g.a) + ' ' + g.as + '</span>' +
      '<span style="background:' + S[g.h][2] + '">' + abbr(g.h) + ' ' + g.hs + '</span><span class="clk">' + short + '</span></div>' +
      '<div class="hint">Press Back to return</div>' +
      '<div class="sample"><b>Sample footage</b>In the app, ' + (live ? 'the live broadcast' : 'the replay') +
      ' comes straight from the school’s stream.</div>' +
      '<div class="scrub">' + (live ? '<span class="lb sm">LIVE</span>' : '') + '<div class="line"><i></i></div></div>';
  }

  // ---------- stage ----------

  stage.innerHTML =
    '<div class="view home" id="vHome">' +
      '<div class="content"><div class="scroller" id="homeScroll">' +
        '<div class="pills">' +
          '<div class="pill" data-f data-act="tab:forYou">For You</div>' +
          '<div class="pill" data-f data-act="tab:scores">Scores</div>' +
          '<div class="pill" data-f data-act="tab:news">News</div>' +
        '</div>' +
        '<div class="pane" data-tab="forYou">' + hero('g1') + '<div class="rows">' +
          row('Live Now', LIVE, '#E5484D') + row('Upcoming', UPCOMING) + row('Replays', REPLAYS) +
          '<section class="row"><h3>Top Stories</h3><div class="track">' + STORIES.map(newsCard).join('') + '</div></section>' +
        '</div></div>' +
        '<div class="pane" data-tab="scores" hidden>' + scoresPane() + '</div>' +
        '<div class="pane" data-tab="standings" hidden>' + standingsPane() + '</div>' +
        '<div class="pane" data-tab="news" hidden><div class="news-grid">' + STORIES.map(newsCard).join('') + '</div></div>' +
      '</div></div>' +
      '<aside class="side"><div class="bg"></div><div class="side-list" id="sideList">' + sidebar() + '</div></aside>' +
    '</div>' +
    '<div class="view detail" id="vDetail" hidden></div>' +
    '<div class="view player" id="vPlayer" hidden></div>' +
    '<div class="toast" id="toast"></div>' +
    '<div class="splash" id="splash"><div class="block">' +
      '<div class="lk"><img src="assets/mark.png" alt=""><span class="wm">Homestand<b>LIVE</b></span></div>' +
      '<div class="tag">Small-college sports, wherever you watch</div>' +
    '</div></div>';

  const $ = (s, r) => (r || stage).querySelector(s);
  const views = { home: $('#vHome'), detail: $('#vDetail'), player: $('#vPlayer') };
  const homeScroll = $('#homeScroll');
  const splash = $('#splash');
  let splashGen = 0;

  function showSplash() {
    splashGen++;
    splash.classList.add('instant');
    splash.classList.remove('zoom', 'gone');
    void splash.offsetWidth;
    splash.classList.remove('instant');
  }

  function zoomSplash() {
    if (splash.classList.contains('gone') || splash.classList.contains('zoom')) return;
    const gen = ++splashGen;
    splash.classList.add('zoom');
    setTimeout(() => { if (gen === splashGen) splash.classList.add('gone'); }, 750);
  }
  const sideList = $('#sideList');

  function fit() {
    stage.style.transform = 'scale(' + screen.clientWidth / 1920 + ')';
  }
  fit();
  if ('ResizeObserver' in window) new ResizeObserver(fit).observe(screen);
  else window.addEventListener('resize', fit);

  // ---------- focus engine ----------

  let view = 'home';
  let cur = null;
  let lastContent = null;
  let detailReturn = null;
  let playerReturn = null;
  let playerFrom = 'home';
  let sideSel = 'nav:home';

  const sec = (e) => e.dataset.sec || 'content';
  const focusables = () => Array.from(views[view].querySelectorAll('[data-f]')).filter((e) => e.offsetParent !== null);
  const pill = (t) => $('.pill[data-act="tab:' + t + '"]');
  const sideItem = () => $('.sitem[data-act="' + sideSel + '"]');

  function pick(from, dir) {
    const a = from.getBoundingClientRect();
    const acx = (a.left + a.right) / 2;
    const acy = (a.top + a.bottom) / 2;
    let best = null;
    let bestScore = Infinity;
    for (const e of focusables()) {
      if (e === from || sec(e) !== sec(from)) continue;
      const b = e.getBoundingClientRect();
      const bcx = (b.left + b.right) / 2;
      const bcy = (b.top + b.bottom) / 2;
      let primary, overlap, orth;
      if (dir === 'right' || dir === 'left') {
        if (dir === 'right' ? b.left <= acx : b.right >= acx) continue;
        primary = dir === 'right' ? Math.max(0, b.left - a.right) : Math.max(0, a.left - b.right);
        overlap = Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) > 0;
        orth = Math.abs(bcy - acy);
      } else {
        if (dir === 'down' ? b.top <= acy : b.bottom >= acy) continue;
        primary = dir === 'down' ? Math.max(0, b.top - a.bottom) : Math.max(0, a.top - b.bottom);
        overlap = Math.min(a.right, b.right) - Math.max(a.left, b.left) > 0;
        orth = Math.abs(bcx - acx);
      }
      const score = overlap ? primary + orth * 0.05 : 1e6 + primary + orth * 2;
      if (score < bestScore) { bestScore = score; best = e; }
    }
    return best;
  }

  function offTop(e, anc) {
    let y = 0;
    while (e && e !== anc) { y += e.offsetTop; e = e.offsetParent; }
    return y;
  }

  function scrollY(el, y) {
    const max = Math.max(0, el.offsetHeight - 1080);
    y = Math.max(0, Math.min(max, y));
    el.style.transform = y ? 'translateY(' + -y + 'px)' : '';
  }

  function reveal(e) {
    const track = e.closest('.track');
    if (track) {
      const vw = track.parentElement.clientWidth;
      let tx = +track.dataset.tx || 0;
      const l = e.offsetLeft;
      const r = l + e.offsetWidth;
      if (r + tx > vw - 20) tx = vw - 20 - r;
      if (l + tx < 4) tx = 4 - l;
      tx = Math.min(0, tx);
      track.dataset.tx = tx;
      track.style.transform = tx ? 'translateX(' + tx + 'px)' : '';
    }
    if (sec(e) === 'side') {
      scrollY(sideList, offTop(e, sideList) - 420);
      return;
    }
    if (view === 'home') {
      if (e.closest('.pills') || e.closest('.hero')) scrollY(homeScroll, 0);
      else {
        const r = e.closest('.row');
        scrollY(homeScroll, r ? offTop(r, homeScroll) - 40 : offTop(e, homeScroll) - 320);
      }
    } else if (view === 'detail') {
      const ds = $('#detailScroll');
      scrollY(ds, e.classList.contains('tvbtn') || e.closest('.dh') ? 0 : offTop(e, ds) - 140);
    }
  }

  function setFocus(e) {
    if (!e) return;
    if (cur) cur.classList.remove('is-focused');
    cur = e;
    e.classList.add('is-focused');
    if (view === 'home') {
      const inSide = sec(e) === 'side';
      views.home.classList.toggle('expanded', inSide);
      if (!inSide) lastContent = e;
    }
    reveal(e);
  }

  function show(v) {
    for (const k in views) views[k].hidden = k !== v;
    if (v !== 'player') views.player.innerHTML = '';   // stop the clip
    view = v;
  }

  function move(dir) {
    if (view === 'player' || !cur) return;
    let n = pick(cur, dir);
    if (!n && view === 'home') {
      if (sec(cur) === 'content' && dir === 'left') n = sideItem();
      else if (sec(cur) === 'side' && dir === 'right') n = lastContent || pill('forYou');
    }
    if (n) setFocus(n);
  }

  function setTab(t) {
    for (const p of stage.querySelectorAll('.pills .pill')) p.classList.toggle('sel', p.dataset.act === 'tab:' + t);
    stage.querySelector('.pills').hidden = t === 'standings';
    for (const p of homeScroll.querySelectorAll('.pane')) p.hidden = p.dataset.tab !== t;
    scrollY(homeScroll, 0);
  }

  function markSide() {
    for (const s of stage.querySelectorAll('.sitem')) s.classList.toggle('sel', s.dataset.act === sideSel);
  }

  let toastTimer = 0;
  function toast(t) {
    const el = $('#toast');
    el.textContent = t;
    el.classList.add('on');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('on'), 2800);
  }

  const NAV_TABS = { 'nav:home': 'forYou', 'nav:scores': 'scores', 'nav:standings': 'standings', 'nav:news': 'news' };

  function select() {
    if (view === 'player' || !cur) return;
    const act = cur.dataset.act || '';
    const i = act.indexOf(':');
    const kind = act.slice(0, i);
    const val = act.slice(i + 1);
    if (kind === 'tab') setTab(val);
    else if (kind === 'game') openDetail(val);
    else if (kind === 'watch') openPlayer(val);
    else if (kind === 'dh') switchDoubleheader(val);
    else if (kind === 'st') {
      for (const p of stage.querySelectorAll('.spills .pill')) p.classList.toggle('sel', p === cur);
      $('.stbody').innerHTML = standingsTable(val);
    }
    else if (kind === 'story') toast('In the app, the full story opens here.');
    else if (kind === 'nav') {
      if (NAV_TABS[act]) {
        sideSel = act;
        markSide();
        setTab(NAV_TABS[act]);
        setFocus(NAV_TABS[act] === 'standings' ? $('.spills .pill.sel') : pill(NAV_TABS[act]));
      } else {
        toast((cur.dataset.label || 'That') + ' has its own page in the app. This preview covers Home, Scores, Standings and News.');
      }
    }
  }

  function openDetail(id) {
    detailReturn = cur;
    views.detail.innerHTML = detail(id);
    show('detail');
    setFocus(views.detail.querySelector('.dh .pill.sel') || views.detail.querySelector('[data-f]'));
  }

  function switchDoubleheader(id) {
    if (cur && cur.classList.contains('sel')) return;
    views.detail.innerHTML = detail(id);
    setFocus(views.detail.querySelector('.dh .pill.sel'));
  }

  function openPlayer(id) {
    playerReturn = cur;
    playerFrom = view;
    views.player.innerHTML = player(id);
    show('player');
    if (cur) cur.classList.remove('is-focused');
    cur = null;
  }

  function back() {
    if (view === 'player') {
      show(playerFrom);
      setFocus(playerReturn);
    } else if (view === 'detail') {
      show('home');
      setFocus(detailReturn || pill('forYou'));
    } else if (cur && sec(cur) === 'side') {
      setFocus(lastContent || pill('forYou'));
    } else {
      setFocus(sideItem());
    }
  }

  function goHome() {
    show('home');
    sideSel = 'nav:home';
    markSide();
    setTab('forYou');
    setFocus(pill('forYou'));
  }

  function reset() {
    views.detail.innerHTML = '';
    views.player.innerHTML = '';
    for (const t of stage.querySelectorAll('.track')) { t.dataset.tx = 0; t.style.transform = ''; }
    scrollY(sideList, 0);
    lastContent = null;
    if (cur) cur.classList.remove('is-focused');
    cur = null;
    goHome();
  }

  // ---------- remote, keyboard, clicks ----------

  function flash(key) {
    if (['up', 'down', 'left', 'right'].includes(key)) {
      const b = pad.querySelector('.pad-dir.' + key);
      b.classList.add('pressed');
      pad.classList.add('pressed-' + key);
      setTimeout(() => { b.classList.remove('pressed'); pad.classList.remove('pressed-' + key); }, 180);
    }
    if (key === 'select') {
      const c = pad.querySelector('.pad-center');
      c.classList.add('pressed');
      setTimeout(() => c.classList.remove('pressed'), 160);
    }
    if (key === 'back' || key === 'home') {
      const k = document.querySelector('.remote .key[data-key="' + key + '"]');
      k.classList.add('pressed');
      setTimeout(() => k.classList.remove('pressed'), 180);
    }
    if (['up', 'down', 'left', 'right', 'select'].includes(key)) {
      swipe.className = 'swipe';
      void swipe.offsetWidth;
      swipe.classList.add('go-' + key);
    }
  }

  const ACTIONS = {
    up: () => move('up'),
    down: () => move('down'),
    left: () => move('left'),
    right: () => move('right'),
    select: select,
    back: back,
    home: goHome
  };

  function input(key, fromTour) {
    if (!fromTour) stopTour();
    flash(key);
    if (ACTIONS[key]) ACTIONS[key]();
  }

  for (const b of document.querySelectorAll('.remote [data-key]')) {
    b.addEventListener('click', () => input(b.dataset.key, false));
  }

  let tvVisible = true;
  const KEYS = { ArrowUp: 'up', ArrowDown: 'down', ArrowLeft: 'left', ArrowRight: 'right', Enter: 'select', ' ': 'select', Escape: 'back', Backspace: 'back' };
  document.addEventListener('keydown', (e) => {
    const k = KEYS[e.key];
    if (!k || e.altKey || e.ctrlKey || e.metaKey || !tvVisible) return;
    const ae = document.activeElement;
    if (ae && ae !== document.body && !ae.closest('.demo')) return;
    if (ae && ae.tagName === 'BUTTON' && k === 'select') return; // the button's own click handles it
    e.preventDefault();
    input(k, false);
  });

  stage.addEventListener('click', (e) => {
    stopTour();
    if (view === 'player') { back(); return; }
    const t = e.target.closest('[data-f]');
    if (!t) return;
    if (t === cur) select();
    else setFocus(t);
  });

  // ---------- guided tour ----------

  let tourId = 0;
  let touring = false;
  let userTookOver = false;
  const STOP = {};

  function say(t) {
    capEl.classList.add('fade');
    setTimeout(() => { capEl.textContent = t; capEl.classList.remove('fade'); }, 180);
  }

  function updateButton() {
    tourBtn.textContent = touring ? 'Stop tour' : (userTookOver || tourId ? 'Replay tour' : 'Start tour');
  }

  function stopTour() {
    userTookOver = true;
    zoomSplash();
    if (!touring) return;
    touring = false;
    tourId++;
    say('Your turn. Swipe to move, click to select, Back to go back.');
    updateButton();
  }

  async function runTour() {
    const id = ++tourId;
    touring = true;
    updateButton();
    reset();
    const alive = () => id === tourId;
    const wait = (ms) => new Promise((res, rej) => setTimeout(() => (alive() ? res() : rej(STOP)), ms));
    const press = async (k, ms) => {
      if (!alive()) throw STOP;
      input(k, true);
      await wait(ms || 650);
    };
    const until = async (k, done, ms, max) => {
      for (let i = 0; i < (max || 14) && !done(); i++) await press(k, ms || 420);
    };
    const act = () => (cur && cur.dataset.act) || '';
    try {
      showSplash();
      say('Opening HomestandLIVE, exactly as the app launches.');
      await wait(1200);
      zoomSplash();
      await wait(1100);
      say('This is HomestandLIVE on Apple TV. There’s no cursor: the remote moves a highlight, called focus.');
      await wait(3400);
      say('Swipe down to the hero. It spotlights the biggest game on right now.');
      await press('down', 2700);
      say('Keep going to Live Now. Football leads off, and the focused card lifts toward you.');
      await press('down', 2700);
      say('Swipe right to the second football game…');
      await press('right', 2000);
      say('…then Carroll at Montana Tech in men’s basketball.');
      await press('right', 2300);
      say('Click to open it. Tonight is a doubleheader, so a toggle up top switches games.');
      await press('select', 3000);
      say('Swipe left and click for the women’s game, played earlier tonight…');
      await press('left', 1000);
      await press('select', 2600);
      say('…and back to the men’s game, still live.');
      await press('right', 1000);
      await press('select', 2200);
      say('Every game page has the live score, score by period, recent plays and team stats.');
      await press('down', 1500);
      await press('down', 1700);
      await press('down', 1700);
      await press('down', 1900);
      say('Watch Live opens the school’s broadcast.');
      await until('up', () => act().startsWith('watch'));
      await wait(600);
      await press('select', 2900);
      say('Press Back to return.');
      await press('back', 1200);
      await press('back', 1700);
      say('Upcoming puts the marquee matchups first.');
      await press('down', 1400);
      await press('right', 900);
      await press('right', 1500);
      say('Replays and top stories round out the home screen.');
      await press('down', 1200);
      await press('down', 2100);
      say('Swipe left to open the sidebar: scores, standings, every sport and every school.');
      await until('left', () => cur && sec(cur) === 'side');
      await wait(1700);
      await until('down', () => act() === 'nav:scores', 520);
      await wait(500);
      say('Scores shows every game by day, across every sport.');
      await press('select', 2100);
      await press('down', 900);
      await press('down', 900);
      await press('down', 1900);
      say('Standings are one swipe away, for every sport.');
      await until('left', () => cur && sec(cur) === 'side', 500, 4);
      await until('down', () => act() === 'nav:standings', 520);
      await wait(400);
      await press('select', 2200);
      say('Switch sports with the pills: here’s men’s basketball.');
      await press('right', 900);
      await press('select', 2000);
      await press('down', 900);
      await press('down', 900);
      await press('down', 1800);
      say('That’s the tour. Now take the remote and try it yourself.');
      await until('left', () => cur && sec(cur) === 'side', 500, 4);
      await until('up', () => act() === 'nav:home', 500);
      await press('select', 800);
    } catch (err) {
      if (err !== STOP) throw err;
      return;
    }
    touring = false;
    updateButton();
  }

  tourBtn.addEventListener('click', () => {
    if (touring) stopTour();
    else runTour();
  });

  // ---------- start ----------

  reset();
  if (reduceMotion) splash.classList.add('gone');
  say(reduceMotion
    ? 'Take the remote: swipe to move the highlight, click to select, Back to go back. Or start the guided tour.'
    : 'Starting the guided tour…');
  updateButton();

  let started = false;
  if ('IntersectionObserver' in window) {
    new IntersectionObserver((entries) => {
      tvVisible = entries[0].isIntersecting;
      if (tvVisible && !started) {
        started = true;
        if (!reduceMotion) setTimeout(() => { if (!userTookOver) runTour(); }, 900);
      }
    }, { threshold: 0.35 }).observe(screen);
  } else if (!reduceMotion) {
    setTimeout(runTour, 900);
  }
})();
