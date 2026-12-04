// The all-NAIA edition's conferences: one table that tools/naia/generate.mjs
// turns into Swift (Shared/) and Kotlin (android/) and the relay's list
// (server/), so the apps and the relay always agree.
//
// Source: each conference site's own calendar feed, standings pages and
// menus (December 2026), checked against Wikipedia's 2026-27 member lists.
// Feed school ids come from the calendar JSON (school.id). Colors are the
// schools' published colors, approximate; the feed overrides them where it
// has a real one, and logos always come from the feed.
//
// Frontier and Cascade stay hand-written in Conference.swift / .kt with
// their demo data. The full NAIA list is in store/NAIA-CONFERENCES.md.

/** School id → [name, nickname, abbreviation, color, secondary color]. Ids are
 *  shared across conferences: a school in two conferences is one school. */
export const SCHOOLS = {
  // Great Southwest (GSAC)
  benmesa: ['Benedictine Mesa', 'Redhawks', 'BUM', 'BA0C2F', 'FFFFFF'],
  erau: ['Embry-Riddle', 'Eagles', 'ERAU', '003594', 'FFC72C'],
  hopeintl: ['Hope International', 'Royals', 'HIU', '1F2A6B', 'C99700'],
  lasierra: ['La Sierra', 'Golden Eagles', 'LSU', '004161', 'F2A900'],
  lifepacific: ['Life Pacific', 'Warriors', 'LPU', '002D72', 'A2AAAD'],
  masters: ["The Master's", 'Mustangs', 'TMU', '003DA5', 'F2A900'],
  nevadastate: ['Nevada State', 'Scorpions', 'NSU', '00385F', '8DC8E8'],
  ouaz: ['Ottawa (Ariz.)', 'Spirit', 'OUAZ', 'F58120', '0B1220'],
  parkgilbert: ['Park Gilbert', 'Buccaneers', 'PARK', 'C99700', '0B1220'],
  soka: ['Soka', 'Lions', 'SUA', '00599C', 'F2A900'],

  // Kansas Collegiate (KCAC)
  avila: ['Avila', 'Eagles', 'AVILA', '4B2E83', 'F2A900'],
  bethanyks: ['Bethany (Kan.)', 'Swedes', 'BCKS', '002D62', 'F2A900'],
  bethelks: ['Bethel (Kan.)', 'Threshers', 'BCK', '862633', 'A2AAAD'],
  evangel: ['Evangel', 'Valor', 'EU', '7A1F2B', 'C99700'],
  friends: ['Friends', 'Falcons', 'FU', '1C1C1C', 'C99700'],
  kwu: ['Kansas Wesleyan', 'Coyotes', 'KWU', '4F2683', 'F2A900'],
  mcpherson: ['McPherson', 'Bulldogs', 'MAC', 'C8102E', '0B1220'],
  okwu: ['Oklahoma Wesleyan', 'Eagles', 'OKWU', 'B3121B', '0B1220'],
  ottawaks: ['Ottawa (Kan.)', 'Braves', 'OU', '1C1C1C', 'C99700'],
  stmaryks: ['Saint Mary', 'Spires', 'USM', '003DA5', 'F2A900'],
  swcks: ['Southwestern (Kan.)', 'Moundbuilders', 'SC', '4F2D7F', 'FFFFFF'],
  sterling: ['Sterling', 'Warriors', 'STER', '002D72', 'C8102E'],
  tabor: ['Tabor', 'Bluejays', 'TAB', '0033A0', 'F2A900'],
  york: ['York (Neb.)', 'Panthers', 'YU', '003087', 'C99700'],

  // Mid-South (MSC)
  betheltn: ['Bethel (Tenn.)', 'Wildcats', 'BUTN', '4B2E83', 'F2A900'],
  campbellsville: ['Campbellsville', 'Tigers', 'CU', '7A1F2B', 'A2AAAD'],
  cumberlandtn: ['Cumberland (Tenn.)', 'Phoenix', 'CUTN', 'C8102E', '0B1220'],
  cumberlands: ['Cumberlands', 'Patriots', 'UC', '8A1538', 'FFFFFF'],
  freedhardeman: ['Freed-Hardeman', 'Lions', 'FHU', '1C1C1C', 'C99700'],
  georgetownky: ['Georgetown (Ky.)', 'Tigers', 'GC', 'F47A20', '0B1220'],
  lindseywilson: ['Lindsey Wilson', 'Blue Raiders', 'LWU', '003DA5', 'FFFFFF'],
  indianatech: ['Indiana Tech', 'Warriors', 'ITU', '0A2240', 'C8102E'],
  lourdes: ['Lourdes', 'Gray Wolves', 'LU', '4B2E83', 'A2AAAD'],
  montreat: ['Montreat', 'Cavaliers', 'MC', '002D72', 'C99700'],
  rochesterchristian: ['Rochester Christian', 'Warriors', 'RCU', '8A1538', 'A2AAAD'],

  // River States (RSC)
  brescia: ['Brescia', 'Bearcats', 'BU', '4B2E83', 'F2A900'],
  iucolumbus: ['IU Columbus', 'Crimson Pride', 'IUC', '990000', 'A2AAAD'],
  iueast: ['IU East', 'Red Wolves', 'IUE', '990000', '0B1220'],
  iukokomo: ['IU Kokomo', 'Cougars', 'IUK', '990000', 'C99700'],
  iusoutheast: ['IU Southeast', 'Grenadiers', 'IUS', '990000', 'FFFFFF'],
  kychristian: ['Kentucky Christian', 'Knights', 'KCU', '003DA5', 'C99700'],
  midway: ['Midway', 'Eagles', 'MU', '00205B', 'C99700'],
  riogrande: ['Rio Grande', 'RedStorm', 'URG', 'C8102E', '0B1220'],
  smwc: ['Saint Mary-of-the-Woods', 'Pomeroys', 'SMWC', '002F6C', 'C99700'],
  wvutech: ['WVU Tech', 'Golden Bears', 'WVUT', '002855', 'EAAA00'],

  // Sooner (SAC)
  ccck: ['Central Christian', 'Tigers', 'CCCK', '1F3D7C', 'F2A900'],
  jbu: ['John Brown', 'Golden Eagles', 'JBU', '124E84', 'F2A900'],
  langston: ['Langston', 'Lions', 'LU', 'F2682B', '0B1220'],
  macu: ['Mid-America Christian', 'Evangels', 'MACU', 'C22033', '0B1220'],
  nelson: ['Nelson', 'Lions', 'NELSON', '502D7F', 'F2A900'],
  okcu: ['Oklahoma City', 'Stars', 'OCU', '00669B', 'FFFFFF'],
  opsu: ['Oklahoma Panhandle State', 'Aggies', 'OPSU', 'D0112B', '0B1220'],
  ozarks: ['College of the Ozarks', 'Bobcats', 'COFO', '8B1B3F', 'FFFFFF'],
  usao: ['Science & Arts', 'Drovers', 'USAO', '00483A', 'FFFFFF'],
  swcu: ['Southwestern Christian', 'Eagles', 'SCU', '0039A6', 'FFFFFF'],
  txwes: ['Texas Wesleyan', 'Rams', 'TXWES', '09347A', 'F2A900'],
  wayland: ['Wayland Baptist', 'Pioneers', 'WBU', '00356E', 'F2A900'],
  arkbaptist: ['Arkansas Baptist', 'Buffaloes', 'ABC', '4B2E83', 'C99700'],
  lcu: ['Louisiana Christian', 'Wildcats', 'LCU', 'E87722', '002D72'],
  texascollege: ['Texas College', 'Steers', 'TC', '4B2E83', 'C99700'],
  jarvis: ['Jarvis Christian', 'Bulldogs', 'JCU', '002D72', 'C99700'],
  mobap: ['Missouri Baptist', 'Spartans', 'MBU', '002D72', 'C8102E'],

  // Southern States (SSAC)
  abac: ['Abraham Baldwin', 'Golden Stallions', 'ABAC', '002D72', 'C99700'],
  andrew: ['Andrew', 'Fighting Tigers', 'AND', '7A1F2B', 'C99700'],
  bluemountain: ['Blue Mountain', 'Toppers', 'BMCU', '002D72', 'C8102E'],
  brewtonparker: ['Brewton-Parker', 'Barons', 'BPCU', '002D72', 'C99700'],
  daltonstate: ['Dalton State', 'Roadrunners', 'DSC', '002D72', '8DC8E8'],
  faulkner: ['Faulkner', 'Eagles', 'FU', 'A6192E', '0B1220'],
  life: ['Life', 'Running Eagles', 'LU', '124734', 'C99700'],
  loyolano: ['Loyola (La.)', 'Wolf Pack', 'LOY', '8A1538', 'C99700'],
  mobile: ['Mobile', 'Rams', 'UM', 'C8102E', '002D72'],
  point: ['Point', 'Skyhawks', 'PU', '002D72', 'F2A900'],
  thomasga: ['Thomas (Ga.)', 'Night Hawks', 'TU', '1C2D5A', 'E87722'],
  utsouthern: ['UT Southern', 'FireHawks', 'UTS', 'A6192E', '1C1C1C'],
  wesleyanga: ['Wesleyan (Ga.)', 'Wolves', 'WC', '4B2E83', 'A2AAAD'],
  williamcarey: ['William Carey', 'Crusaders', 'WCU', 'A6192E', 'FFFFFF'],
  xavierla: ['Xavier (La.)', 'Gold Rush', 'XULA', 'C99700', '1C1C1C'],

  // Sun
  avemaria: ['Ave Maria', 'Gyrenes', 'AVE', '00205B', '006341'],
  coastalga: ['Coastal Georgia', 'Mariners', 'CCGA', '002D72', '8DC8E8'],
  fmu: ['Florida Memorial', 'Lions', 'FMU', '006341', 'F2A900'],
  keiser: ['Keiser', 'Seahawks', 'KU', '00205B', 'A2AAAD'],
  ncf: ['New College of Florida', 'Mighty Banyans', 'NCF', '041E42', '00A3AD'],
  scad: ['SCAD Savannah', 'Bees', 'SCAD', '1C1C1C', 'F2A900'],
  southeastern: ['Southeastern', 'Fire', 'SEU', 'A6192E', '1C1C1C'],
  stthomasfl: ['St. Thomas (Fla.)', 'Bobcats', 'STU', '006341', 'F2A900'],
  warner: ['Warner', 'Royals', 'WU', '002D72', 'C99700'],
  webber: ['Webber International', 'Warriors', 'WIU', '002D72', 'C8102E'],
  brenau: ['Brenau', 'Golden Tigers', 'BU', '1C1C1C', 'F2A900'],
  spartanburg: ['Spartanburg Methodist', 'Pioneers', 'SMC', '002D72', 'F2A900'],
  truett: ['Truett McConnell', 'Bears', 'TMU', '002D72', 'C99700'],
};

/** Schools that already exist in the hand-written Frontier/Cascade data. */
export const EXISTING = { acu: 'SampleData.arizonaChristian' };

const TEAM = ['football', 'mensBasketball', 'womensBasketball', 'volleyball', 'mensSoccer', 'womensSoccer', 'baseball', 'softball'];
const noFootball = TEAM.filter(s => s !== 'football');

/** Wheel order after Frontier: alphabetical. Sports are Swift case names. */
export const CONFERENCES = [
  {
    id: 'gsac', name: 'Great Southwest Athletic Conference', shortName: 'Great Southwest', abbreviation: 'GSAC',
    host: 'gsacsports.org', region: 'California · Arizona · Nevada', colorHex: '9E3A26', timeZone: 'America/Los_Angeles',
    schoolIDs: { 1: 'acu', 2: 'hopeintl', 3: 'lifepacific', 5: 'ouaz', 7: 'masters', 14: 'benmesa', 17: 'parkgilbert', 18: 'erau', 19: 'soka', 22: 'lasierra' },
    fullMembers: ['acu', 'benmesa', 'erau', 'hopeintl', 'lasierra', 'lifepacific', 'masters', 'nevadastate', 'ouaz', 'parkgilbert', 'soka'],
    affiliates: {}, affiliateLabel: 'Affiliates',
    standingsSports: noFootball, standingsPaths: {},
    schoolNames: { OUAZ: 'ouaz', 'Benedictine Mesa': 'benmesa', 'Park Gilbert': 'parkgilbert' },
  },
  {
    id: 'kcac', name: 'Kansas Collegiate Athletic Conference', shortName: 'Kansas Collegiate', abbreviation: 'KCAC',
    host: 'kcacsports.com', region: 'Kansas · Missouri · Oklahoma · Nebraska', colorHex: '5B2C83', timeZone: 'America/Chicago',
    schoolIDs: { 1: 'avila', 2: 'bethanyks', 3: 'bethelks', 4: 'friends', 5: 'kwu', 6: 'mcpherson', 7: 'okwu', 8: 'ottawaks', 9: 'swcks', 10: 'sterling', 11: 'tabor', 12: 'stmaryks', 14: 'york', 20: 'evangel', 42: 'okcu', 43: 'txwes', 44: 'wayland', 45: 'ccck' },
    fullMembers: ['avila', 'bethanyks', 'bethelks', 'evangel', 'friends', 'kwu', 'mcpherson', 'okwu', 'ottawaks', 'stmaryks', 'swcks', 'sterling', 'tabor', 'york'],
    // Its associates play swimming and flag football, which the apps don't show yet.
    affiliates: {}, affiliateLabel: 'Affiliates',
    others: ['okcu', 'txwes', 'wayland', 'ccck'],
    standingsSports: TEAM, standingsPaths: {},
    schoolNames: {
      'Avila University': 'avila', 'Bethany College': 'bethanyks', 'Bethel College': 'bethelks', 'Evangel University': 'evangel',
      'Friends University': 'friends', 'Kansas Wesleyan University': 'kwu', 'McPherson College': 'mcpherson',
      'Oklahoma Wesleyan University': 'okwu', 'Ottawa University': 'ottawaks', 'University of Saint Mary': 'stmaryks',
      'Southwestern College': 'swcks', 'Sterling College': 'sterling', 'Tabor College': 'tabor', 'York University': 'york',
      'Oklahoma City University': 'okcu', 'Texas Wesleyan University': 'txwes', 'Wayland Baptist University': 'wayland',
      'Central Christian College (Kan.)': 'ccck',
    },
  },
  {
    id: 'midsouth', name: 'Mid-South Conference', shortName: 'Mid-South', abbreviation: 'MSC',
    host: 'mid-southconference.org', region: 'Kentucky · Tennessee', colorHex: 'A6192E', timeZone: 'America/Chicago',
    schoolIDs: { 2: 'betheltn', 3: 'campbellsville', 4: 'cumberlandtn', 5: 'freedhardeman', 6: 'cumberlands', 7: 'georgetownky', 8: 'lindseywilson', 10: 'brewtonparker', 12: 'indianatech', 15: 'life', 17: 'midway', 20: 'riogrande' },
    fullMembers: ['betheltn', 'campbellsville', 'cumberlandtn', 'cumberlands', 'freedhardeman', 'georgetownky', 'lindseywilson'],
    affiliates: {
      brewtonparker: ['womensWrestling'], indianatech: ['womensWrestling'], life: ['womensWrestling'],
      lourdes: ['womensWrestling'], montreat: ['womensWrestling'], rochesterchristian: ['womensWrestling'],
      midway: ['wrestling'], riogrande: ['wrestling', 'womensWrestling'],
    },
    affiliateLabel: 'Wrestling affiliates',
    standingsSports: TEAM, standingsPaths: {},
    schoolNames: {
      'Bethel University (Tenn.)': 'betheltn', 'Campbellsville University (Ky.)': 'campbellsville',
      'Cumberland University (Tenn.)': 'cumberlandtn', 'Freed-Hardeman University (Tenn.)': 'freedhardeman',
      'University of the Cumberlands (Ky.)': 'cumberlands', 'Georgetown College (Ky.)': 'georgetownky',
      'Lindsey Wilson University (Ky.)': 'lindseywilson', 'Brewton-Parker College (Ga.)': 'brewtonparker',
      'Life University (Ga.)': 'life', 'Midway University (Ky.)': 'midway', 'Midway (Ky.)': 'midway',
      'University of Rio Grande (Ohio)': 'riogrande', 'Rio Grande (Ohio)': 'riogrande',
    },
  },
  {
    id: 'riverstates', name: 'River States Conference', shortName: 'River States', abbreviation: 'RSC',
    host: 'riverstatesconference.com', region: 'Kentucky · Indiana · Ohio · West Virginia', colorHex: '00708A', timeZone: 'America/New_York',
    schoolIDs: { 2: 'brescia', 3: 'iueast', 4: 'iukokomo', 5: 'iucolumbus', 6: 'iusoutheast', 7: 'midway', 11: 'riogrande', 12: 'smwc', 14: 'wvutech', 25: 'kychristian' },
    fullMembers: ['brescia', 'iucolumbus', 'iueast', 'iukokomo', 'iusoutheast', 'kychristian', 'midway', 'riogrande', 'smwc', 'wvutech'],
    // Its affiliates (Campbellsville, Cumberland, Georgetown) play men's volleyball, which the apps don't show yet.
    affiliates: {}, affiliateLabel: 'Affiliates',
    // This site's own paths for women's basketball and volleyball.
    standingsSports: noFootball, standingsPaths: { womensBasketball: 'wbb', volleyball: 'wvb' },
    schoolNames: {
      'Brescia University': 'brescia', 'Indiana University East': 'iueast', 'Indiana University Kokomo': 'iukokomo',
      'Indiana University Columbus': 'iucolumbus', 'Indiana University Southeast': 'iusoutheast',
      'Midway University': 'midway', 'University of Rio Grande': 'riogrande',
      'Saint Mary-of-the-Woods College': 'smwc', 'St. Mary-of-the-Woods': 'smwc',
      'West Virginia University Institute of Technology': 'wvutech', 'Kentucky Christian University': 'kychristian',
    },
  },
  {
    id: 'sooner', name: 'Sooner Athletic Conference', shortName: 'Sooner', abbreviation: 'SAC',
    host: 'soonerathletic.org', region: 'Oklahoma · Texas · Kansas · Arkansas · Missouri', colorHex: '8C1D40', timeZone: 'America/Chicago',
    schoolIDs: { 1: 'ccck', 2: 'jbu', 3: 'langston', 4: 'macu', 5: 'okcu', 6: 'opsu', 7: 'nelson', 8: 'swcu', 9: 'txwes', 10: 'usao', 11: 'wayland', 31: 'lcu', 36: 'ozarks' },
    fullMembers: ['ccck', 'jbu', 'langston', 'macu', 'nelson', 'okcu', 'opsu', 'ozarks', 'usao', 'swcu', 'txwes', 'wayland'],
    affiliates: {
      arkbaptist: ['football'], lcu: ['football'], ouaz: ['football'], texascollege: ['football'],
      jarvis: ['wrestling', 'womensWrestling'], mobap: ['womensWrestling'],
    },
    affiliateLabel: 'Football & wrestling affiliates',
    standingsSports: TEAM, standingsPaths: {},
    schoolNames: {
      'Central Christian (Kan.)': 'ccck', 'John Brown (Ark.)': 'jbu', 'Langston (Okla.)': 'langston',
      'Mid-America Christian (Okla.)': 'macu', 'Nelson (Texas)': 'nelson', 'Panhandle State': 'opsu',
      'Southwestern Christian (Okla.)': 'swcu', 'Science & Arts (Okla.)': 'usao', 'Wayland Baptist (Texas)': 'wayland',
      'College of the Ozarks (Mo.)': 'ozarks', OUAZ: 'ouaz',
    },
  },
  {
    id: 'ssac', name: 'Southern States Athletic Conference', shortName: 'Southern States', abbreviation: 'SSAC',
    host: 'ssacsports.com', region: 'Alabama · Georgia · Louisiana · Mississippi · Tennessee', colorHex: '1B365D', timeZone: 'America/Chicago',
    schoolIDs: { 1: 'bluemountain', 2: 'brewtonparker', 3: 'daltonstate', 6: 'loyolano', 9: 'mobile', 10: 'williamcarey', 12: 'faulkner', 18: 'xavierla', 30: 'point', 39: 'life', 46: 'thomasga', 47: 'utsouthern', 49: 'abac', 50: 'andrew', 51: 'wesleyanga', 53: 'stthomasfl', 54: 'keiser', 55: 'ncf', 56: 'southeastern' },
    fullMembers: ['abac', 'andrew', 'bluemountain', 'brewtonparker', 'daltonstate', 'faulkner', 'life', 'loyolano', 'mobile', 'point', 'thomasga', 'utsouthern', 'wesleyanga', 'williamcarey', 'xavierla'],
    affiliates: { keiser: ['wrestling'], ncf: ['wrestling'], southeastern: ['wrestling'], stthomasfl: ['wrestling'] },
    affiliateLabel: 'Wrestling affiliates',
    standingsSports: noFootball, standingsPaths: { volleyball: 'vball' },
    schoolNames: {
      ABAC: 'abac', 'Abraham Baldwin Agricultural College': 'abac', 'Andrew College': 'andrew',
      'Blue Mountain Christian': 'bluemountain', 'Brewton-Parker Christian': 'brewtonparker', 'Dalton State College': 'daltonstate',
      'Faulkner University': 'faulkner', 'Life University': 'life', 'Loyola University': 'loyolano',
      'University of Mobile': 'mobile', 'Point University': 'point', 'Thomas University': 'thomasga',
      'Wesleyan College': 'wesleyanga', 'William Carey University': 'williamcarey', Xavier: 'xavierla',
      'Xavier University of Louisiana': 'xavierla', 'St. Thomas University': 'stthomasfl', 'Keiser University': 'keiser',
      'Southeastern University': 'southeastern',
    },
  },
  {
    id: 'sun', name: 'The Sun Conference', shortName: 'Sun', abbreviation: 'SUN',
    host: 'thesunconference.com', region: 'Florida · Georgia', colorHex: 'E87722', timeZone: 'America/New_York',
    schoolIDs: { 3: 'fmu', 4: 'keiser', 6: 'stthomasfl', 7: 'warner', 8: 'webber', 11: 'southeastern', 13: 'avemaria', 17: 'coastalga', 29: 'ncf' },
    fullMembers: ['avemaria', 'coastalga', 'fmu', 'keiser', 'ncf', 'scad', 'southeastern', 'stthomasfl', 'warner', 'webber'],
    affiliates: {
      brenau: ['beachVolleyball'], loyolano: ['beachVolleyball'], mobile: ['beachVolleyball'], spartanburg: ['beachVolleyball'],
      truett: ['beachVolleyball'], williamcarey: ['beachVolleyball'], thomasga: ['football'],
    },
    affiliateLabel: 'Beach volleyball & football affiliates',
    // This site's own paths for football, volleyball and beach volleyball.
    standingsSports: ['football', 'volleyball', 'beachVolleyball', ...noFootball.filter(s => s !== 'volleyball')],
    standingsPaths: { football: 'fb', volleyball: 'vball', beachVolleyball: 'beachvolleyball' },
    schoolNames: {
      SCAD: 'scad', 'St. Thomas': 'stthomasfl', "Webber Int'l": 'webber', 'Mobile (Ala.)': 'mobile', Loyola: 'loyolano',
      Thomas: 'thomasga',
    },
  },
];

