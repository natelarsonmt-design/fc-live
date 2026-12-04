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
//
// platform: 'sidearm' (default: calendar JSON, standings pages, rss.aspx) or
// 'presto' (PrestoSports: one iCalendar feed per sport in prestoSports, the
// headlines RSS, no standings). The generator fills in the defaults
// (schoolIDs, affiliates, standings) that PrestoSports entries leave out.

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

  // ---- PrestoSports conferences (no logos or colors in their feeds) ----

  // American Midwest (AMC)
  centralbaptist: ['Central Baptist', 'Mustangs', 'CBC', '002D72', 'C99700'],
  columbiamo: ['Columbia (Mo.)', 'Cougars', 'CCMO', '002D72', 'A2AAAD'],
  cottey: ['Cottey', 'Comets', 'COT', '4B2E83', 'FFFFFF'],
  crowleysridge: ["Crowley's Ridge", 'Pioneers', 'CRC', '002D72', 'C99700'],
  hlg: ['Hannibal-LaGrange', 'Trojans', 'HLGU', '002D72', 'C8102E'],
  harrisstowe: ['Harris-Stowe', 'Hornets', 'HSSU', '00205B', 'F2A900'],
  mission: ['Mission', 'Patriots', 'MU', '002D72', 'C8102E'],
  stephens: ['Stephens', 'Stars', 'SC', '1C1C1C', 'C99700'],
  uhsp: ['Health Sciences & Pharmacy', 'Eutectics', 'UHSP', '8A1538', 'A2AAAD'],
  williamsbaptist: ['Williams Baptist', 'Eagles', 'WBU', '4B2E83', 'A2AAAD'],

  // Appalachian (AAC)
  bluefield: ['Bluefield', 'Rams', 'BU', '002D72', 'C8102E'],
  bryan: ['Bryan', 'Lions', 'BC', '7A1F2B', 'C99700'],
  ciu: ['Columbia International', 'Rams', 'CIU', '002D72', 'C99700'],
  columbiasc: ['Columbia (S.C.)', 'Koalas', 'CCSC', '4B2E83', 'C99700'],
  johnsontn: ['Johnson (Tenn.)', 'Royals', 'JU', '002D72', 'C99700'],
  milligan: ['Milligan', 'Buffaloes', 'MU', 'E87722', '1C1C1C'],
  pikeville: ['Pikeville', 'Bears', 'UPIKE', 'C8102E', '1C1C1C'],
  reinhardt: ['Reinhardt', 'Eagles', 'RU', '002D72', 'C8102E'],
  tnwesleyan: ['Tennessee Wesleyan', 'Bulldogs', 'TWU', '4B2E83', 'A2AAAD'],
  unionky: ['Union Commonwealth', 'Bulldogs', 'UC', '7A1F2B', 'A2AAAD'],

  // California Pacific (Cal Pac)
  nnmc: ['Northern New Mexico', 'Eagles', 'NNMC', '00205B', 'C99700'],
  pacificunion: ['Pacific Union', 'Pioneers', 'PUC', '002D72', 'C99700'],
  stanton: ['Stanton', 'Bobcats', 'SU', '002D72', 'C99700'],
  westcliff: ['Westcliff', 'Warriors', 'WU', '00205B', 'C8102E'],

  // Chicagoland (CCAC)
  calumet: ['Calumet', 'Crimson Wave', 'CCSJ', 'A6192E', '1C1C1C'],
  governorsstate: ['Governors State', 'Jaguars', 'GSU', '00205B', '8DC8E8'],
  holycross: ['Holy Cross (Ind.)', 'Saints', 'HCC', '4B2E83', 'A2AAAD'],
  iunorthwest: ['IU Northwest', 'RedHawks', 'IUN', '990000', 'FFFFFF'],
  iusb: ['IU South Bend', 'Titans', 'IUSB', '990000', 'A2AAAD'],
  judson: ['Judson', 'Eagles', 'JU', '7A1F2B', 'A2AAAD'],
  mountmary: ['Mount Mary', 'Blue Angels', 'MMU', '002D72', 'FFFFFF'],
  olivet: ['Olivet Nazarene', 'Tigers', 'ONU', '4B2E83', 'C99700'],
  sxu: ['Saint Xavier', 'Cougars', 'SXU', 'A6192E', '1C1C1C'],
  stfrancisil: ['St. Francis (Ill.)', 'Fighting Saints', 'USF', '002D72', 'C99700'],
  viterbo: ['Viterbo', 'V-Hawks', 'VU', '4B2E83', 'C99700'],

  // Continental (independents)
  carolinanc: ['Carolina', 'Bruins', 'CU', '00205B', 'C99700'],
  champion: ['Champion Christian', 'Tigers', 'CCC', '002D72', 'C8102E'],
  fisher: ['Fisher', 'Falcons', 'FC', '00205B', 'C99700'],
  floridacollege: ['Florida College', 'Falcons', 'FLC', '002D72', 'C8102E'],
  floridanational: ['Florida National', 'Conquistadors', 'FNU', '00205B', 'C8102E'],
  ggc: ['Georgia Gwinnett', 'Grizzlies', 'GGC', '006341', 'A2AAAD'],
  gseast: ['Georgia Southern–East Georgia', 'Golden Eagles', 'GSEG', '00205B', 'C99700'],
  haskell: ['Haskell', 'Fighting Indians', 'HINU', '4B2E83', 'C99700'],
  hesston: ['Hesston', 'Larks', 'HC', '00205B', 'A2AAAD'],
  morris: ['Morris', 'Hornets', 'MC', '002D72', 'C99700'],
  ussu: ['US Sports University', '', 'USSU', '00205B', 'C8102E'],
  victoria: ['Victoria', 'Vikes', 'UVIC', '00205B', 'C99700'],
  washadventist: ['Washington Adventist', 'Shock', 'WAU', '00205B', 'A2AAAD'],

  // Crossroads League
  bethelin: ['Bethel (Ind.)', 'Pilots', 'BUIN', '002D72', 'C8102E'],
  goshen: ['Goshen', 'Maple Leafs', 'GC', '7A1F2B', 'A2AAAD'],
  grace: ['Grace', 'Lancers', 'GRC', '002D72', 'C99700'],
  huntington: ['Huntington', 'Foresters', 'HU', '2F5B2E', 'F2A900'],
  iwu: ['Indiana Wesleyan', 'Wildcats', 'IWU', '4B2E83', 'A2AAAD'],
  marian: ['Marian', 'Knights', 'MU', '00205B', 'C99700'],
  mvnu: ['Mount Vernon Nazarene', 'Cougars', 'MVNU', '00205B', 'C99700'],
  sfin: ['Saint Francis (Ind.)', 'Cougars', 'USFI', '00205B', 'C99700'],
  springarbor: ['Spring Arbor', 'Cougars', 'SAU', '1C1C1C', 'E87722'],
  taylor: ['Taylor', 'Trojans', 'TU', '002D72', 'A2AAAD'],

  // Great Plains (GPAC)
  briarcliff: ['Briar Cliff', 'Chargers', 'BCU', '4B2E83', 'C99700'],
  csm: ['College of Saint Mary', 'Flames', 'CSM', '00205B', 'C99700'],
  concordiane: ['Concordia (Neb.)', 'Bulldogs', 'CUNE', '00205B', 'C99700'],
  doane: ['Doane', 'Tigers', 'DOANE', 'E87722', '1C1C1C'],
  dordt: ['Dordt', 'Defenders', 'DU', 'C99700', '1C1C1C'],
  dwu: ['Dakota Wesleyan', 'Tigers', 'DWU', '00205B', 'C99700'],
  hastings: ['Hastings', 'Broncos', 'HC', 'C8102E', 'FFFFFF'],
  midland: ['Midland', 'Warriors', 'MU', 'E87722', '1C1C1C'],
  morningside: ['Morningside', 'Mustangs', 'MSU', '4B2E83', 'FFFFFF'],
  mountmarty: ['Mount Marty', 'Lancers', 'MMTY', 'C99700', '1C1C1C'],
  nwciowa: ['Northwestern (Iowa)', 'Red Raiders', 'NWC', 'C8102E', '1C1C1C'],
  waldorf: ['Waldorf', 'Warriors', 'WU', '6CACE4', 'FFFFFF'],

  // HBCU Athletic Conference (HBCUAC)
  dillard: ['Dillard', 'Bleu Devils', 'DU', '00205B', 'FFFFFF'],
  fisk: ['Fisk', 'Bulldogs', 'FU', 'C99700', '00205B'],
  hustontillotson: ['Huston-Tillotson', 'Rams', 'HT', '4B2E83', 'C99700'],
  oakwood: ['Oakwood', 'Ambassadors', 'OU', '00205B', 'C99700'],
  paulquinn: ['Paul Quinn', 'Tigers', 'PQC', '4B2E83', 'C99700'],
  philandersmith: ['Philander Smith', 'Panthers', 'PSU', '4B2E83', 'C99700'],
  rust: ['Rust', 'Bearcats', 'RC', '00205B', 'FFFFFF'],
  stillman: ['Stillman', 'Tigers', 'SC', '4B2E83', 'C99700'],
  suno: ['SUNO', 'Knights', 'SUNO', '00205B', 'C99700'],
  talladega: ['Talladega', 'Tornadoes', 'TAL', 'C8102E', '00205B'],
  tougaloo: ['Tougaloo', 'Bulldogs', 'TOU', '00205B', 'C8102E'],
  uvi: ['Virgin Islands', 'Buccaneers', 'UVI', '00205B', 'C99700'],
  voorhees: ['Voorhees', 'Tigers', 'VU', 'C8102E', '00205B'],
  wilberforce: ['Wilberforce', 'Bulldogs', 'WIL', '00205B', 'C99700'],
  wiley: ['Wiley', 'Wildcats', 'WU', '4B2E83', 'FFFFFF'],

  // Heart of America
  baker: ['Baker', 'Wildcats', 'BU', '4B2E83', '1C1C1C'],
  benedictineks: ['Benedictine (Kan.)', 'Ravens', 'BCKS', 'C8102E', '1C1C1C'],
  centralmethodist: ['Central Methodist', 'Eagles', 'CMU', '4B2E83', 'C99700'],
  clarke: ['Clarke', 'Pride', 'CU', '00205B', 'A2AAAD'],
  culverstockton: ['Culver-Stockton', 'Wildcats', 'CSC', '00205B', 'C8102E'],
  graceland: ['Graceland', 'Yellowjackets', 'GU', '00205B', 'F2A900'],
  grandview: ['Grand View', 'Vikings', 'GVU', 'C8102E', 'FFFFFF'],
  mnu: ['MidAmerica Nazarene', 'Pioneers', 'MNU', 'C8102E', '00205B'],
  mountmercy: ['Mount Mercy', 'Mustangs', 'MMU', '00205B', 'C99700'],
  movalley: ['Missouri Valley', 'Vikings', 'MVC', '4B2E83', 'C99700'],
  parkmo: ['Park', 'Pirates', 'PU', 'C99700', '1C1C1C'],
  perustate: ['Peru State', 'Bobcats', 'PSC', '00205B', 'FFFFFF'],
  stambrose: ['St. Ambrose', 'Fighting Bees', 'SAU', '00205B', 'FFFFFF'],
  williampenn: ['William Penn', 'Statesmen', 'WPU', '1F3D2A', 'C99700'],
  williamwoods: ['William Woods', 'Owls', 'WWU', '00205B', 'C8102E'],

  // Red River (RRAC)
  lsua: ['LSU Alexandria', 'Generals', 'LSUA', '4B2E83', 'C99700'],
  lsus: ['LSU Shreveport', 'Pilots', 'LSUS', '4B2E83', 'C99700'],
  northamerican: ['North American', 'Stallions', 'NAU', '00205B', 'C99700'],
  ollu: ['Our Lady of the Lake', 'Saints', 'OLLU', '00205B', 'C99700'],
  southwest: ['Southwest (N.M.)', 'Mustangs', 'USW', '00205B', 'C8102E'],
  tamusa: ['Texas A&M–San Antonio', 'Jaguars', 'TAMUSA', '7A1F2B', 'C99700'],
  tamut: ['Texas A&M–Texarkana', 'Eagles', 'TAMUT', '00205B', 'C99700'],
  tamuv: ['Texas A&M–Victoria', 'Jaguars', 'TAMUV', 'C8102E', '1C1C1C'],
  untdallas: ['UNT Dallas', 'Trailblazers', 'UNTD', '006341', '1C1C1C'],

  // Wolverine-Hoosier (WHAC)
  aquinas: ['Aquinas', 'Saints', 'AQ', '8A1538', 'C99700'],
  cleary: ['Cleary', 'Cougars', 'CLU', '00205B', 'A2AAAD'],
  cornerstone: ['Cornerstone', 'Golden Eagles', 'CU', '8A1538', 'C99700'],
  defiance: ['Defiance', 'Yellow Jackets', 'DC', '4B2E83', 'F2A900'],
  ltu: ['Lawrence Tech', 'Blue Devils', 'LTU', '00205B', 'C8102E'],
  madonna: ['Madonna', 'Crusaders', 'MU', '006341', 'C99700'],
  umd: ['Michigan-Dearborn', 'Wolverines', 'UMD', '00205B', 'F2A900'],
  unoh: ['Northwestern Ohio', 'Racers', 'UNOH', '1C1C1C', 'C99700'],
};

/** Schools that already exist in the hand-written Frontier/Cascade data. */
export const EXISTING = { acu: 'SampleData.arizonaChristian', simpson: 'SampleData.simpson' };

const TEAM = ['football', 'mensBasketball', 'womensBasketball', 'volleyball', 'mensSoccer', 'womensSoccer', 'baseball', 'softball'];
const noFootball = TEAM.filter(s => s !== 'football');
/** Sports read from PrestoSports iCalendar feeds (matchups only; meets such
 *  as golf and cross country list no opponents). */
const PRESTO_TEAM = TEAM;
const PRESTO_NO_FOOTBALL = noFootball;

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

  // ---- PrestoSports conferences ----
  // Read from each sport's published iCalendar feed
  // (/sports/<code>/<season>/schedule?print=ical) and the headlines RSS.
  // No standings yet: their standings pages were failing (HTTP 500) when
  // this was built. schoolNames lists every spelling the feeds use; the
  // feed ids are made up by the generator (1, 2, 3, … in member order).
  {
    id: 'aac', name: 'Appalachian Athletic Conference', shortName: 'Appalachian', abbreviation: 'AAC',
    host: 'aacsports.com', region: 'Tennessee · Georgia · Carolinas · Virginia · Kentucky', colorHex: '1D4F91', timeZone: 'America/New_York',
    platform: 'presto', prestoSports: PRESTO_TEAM,
    fullMembers: ['bluefield', 'brenau', 'bryan', 'ciu', 'columbiasc', 'johnsontn', 'milligan', 'montreat', 'pikeville', 'reinhardt', 'spartanburg', 'tnwesleyan', 'truett', 'unionky'],
    schoolNames: {
      'Bluefield (VA)': 'bluefield', 'Brenau (GA)': 'brenau', 'Bryan (TN)': 'bryan', 'CIU (SC)': 'ciu', 'Columbia (SC)': 'columbiasc',
      'Johnson (TN)': 'johnsontn', 'Milligan (TN)': 'milligan', 'Montreat (NC)': 'montreat', 'Pikeville (KY)': 'pikeville',
      'Reinhardt (GA)': 'reinhardt', 'Spartanburg Methodist': 'spartanburg', 'Tennessee Wesleyan': 'tnwesleyan',
      'Truett McConnell': 'truett', 'Union Commonwealth': 'unionky',
    },
  },
  {
    id: 'amc', name: 'American Midwest Conference', shortName: 'American Midwest', abbreviation: 'AMC',
    host: 'amcsportsonline.com', region: 'Missouri · Arkansas', colorHex: '7A1F2B', timeZone: 'America/Chicago',
    platform: 'presto', prestoSports: PRESTO_NO_FOOTBALL,
    fullMembers: ['centralbaptist', 'columbiamo', 'cottey', 'crowleysridge', 'hlg', 'harrisstowe', 'mission', 'stephens', 'uhsp', 'williamsbaptist'],
    schoolNames: {
      'Central Baptist': 'centralbaptist', Columbia: 'columbiamo', 'Columbia (MO)': 'columbiamo', Cottey: 'cottey',
      "Crowley's Ridge": 'crowleysridge', 'Hannibal-LaGrange': 'hlg', 'Hannibal-LaGrange (MO)': 'hlg',
      'Harris-Stowe': 'harrisstowe', 'Harris-Stowe (MO)': 'harrisstowe', Mission: 'mission', Stephens: 'stephens',
      'Health Sciences and Pharmacy': 'uhsp', 'Williams Baptist': 'williamsbaptist',
    },
  },
  {
    id: 'calpac', name: 'California Pacific Conference', shortName: 'Cal Pac', abbreviation: 'CALPAC',
    host: 'calpacathletics.com', region: 'California · New Mexico', colorHex: '00629B', timeZone: 'America/Los_Angeles',
    platform: 'presto', prestoSports: PRESTO_NO_FOOTBALL,
    fullMembers: ['nnmc', 'pacificunion', 'simpson', 'stanton', 'westcliff'],
    schoolNames: {
      'Northern New Mexico': 'nnmc', 'Pacific Union (CA)': 'pacificunion', 'Simpson (CA)': 'simpson',
      'Stanton (CA)': 'stanton', 'Westcliff (CA)': 'westcliff',
    },
  },
  {
    id: 'ccac', name: 'Chicagoland Collegiate Athletic Conference', shortName: 'Chicagoland', abbreviation: 'CCAC',
    host: 'ccacsports.com', region: 'Illinois · Indiana · Wisconsin', colorHex: '4A5D23', timeZone: 'America/Chicago',
    platform: 'presto', prestoSports: PRESTO_NO_FOOTBALL,
    fullMembers: ['calumet', 'governorsstate', 'holycross', 'iunorthwest', 'iusb', 'judson', 'mountmary', 'olivet', 'sxu', 'stfrancisil', 'viterbo'],
    schoolNames: {
      'Calumet (IN)': 'calumet', 'Governors State': 'governorsstate', 'Holy Cross': 'holycross', 'Indiana Northwest': 'iunorthwest',
      'Indiana South Bend': 'iusb', 'Indiana South Bend (IN)': 'iusb', 'Judson (IL)': 'judson', 'Mount Mary': 'mountmary',
      'Olivet Nazarene (IL)': 'olivet', 'Saint Xavier (IL)': 'sxu', 'St. Francis (IL)': 'stfrancisil', Viterbo: 'viterbo',
    },
  },
  {
    id: 'continental', name: 'Continental Athletic Conference', shortName: 'Continental', abbreviation: 'CAC',
    host: 'continentalathletics.com', region: 'Independents from coast to coast', colorHex: '3D4F7C', timeZone: 'America/New_York',
    platform: 'presto', prestoSports: PRESTO_NO_FOOTBALL,
    fullMembers: ['arkbaptist', 'carolinanc', 'champion', 'fisher', 'floridacollege', 'floridanational', 'ggc', 'gseast', 'haskell', 'hesston', 'morris', 'ussu', 'victoria', 'washadventist'],
    schoolNames: {
      'Arkansas Baptist': 'arkbaptist', 'Carolina (N.C.)': 'carolinanc', 'Champion Christian College': 'champion',
      'Fisher (MA)': 'fisher', 'Florida College (FL)': 'floridacollege', 'Florida National (FL)': 'floridanational',
      'Georgia Gwinnett': 'ggc', 'Georgia Gwinnett College': 'ggc', 'Georgia Southern Golden Eagles': 'gseast',
      Haskell: 'haskell', 'Hesston College': 'hesston', Morris: 'morris', 'United States Sports University': 'ussu',
      Victoria: 'victoria', 'University of Victoria': 'victoria', 'Washington Adventist (MD)': 'washadventist',
    },
  },
  {
    id: 'crossroads', name: 'Crossroads League', shortName: 'Crossroads', abbreviation: 'CL',
    host: 'crossroadsleague.com', region: 'Indiana · Ohio · Michigan', colorHex: 'B5121B', timeZone: 'America/New_York',
    platform: 'presto', prestoSports: PRESTO_TEAM,
    fullMembers: ['bethelin', 'goshen', 'grace', 'huntington', 'iwu', 'marian', 'mvnu', 'sfin', 'springarbor', 'taylor'],
    schoolNames: {
      'Bethel (IN)': 'bethelin', 'Goshen (IN)': 'goshen', 'Grace (IN)': 'grace', 'Huntington (IN)': 'huntington',
      'Indiana Wesleyan (IN)': 'iwu', 'Marian (IN)': 'marian', 'Mount Vernon Nazarene (OH)': 'mvnu',
      'Saint Francis (Ind.)': 'sfin', 'Saint Francis (IN)': 'sfin', 'Spring Arbor (MI)': 'springarbor', 'Taylor (IN)': 'taylor',
    },
  },
  {
    id: 'gpac', name: 'Great Plains Athletic Conference', shortName: 'Great Plains', abbreviation: 'GPAC',
    host: 'gpacsports.com', region: 'Nebraska · Iowa · South Dakota', colorHex: '1F3D7C', timeZone: 'America/Chicago',
    platform: 'presto', prestoSports: PRESTO_TEAM,
    fullMembers: ['briarcliff', 'csm', 'concordiane', 'doane', 'dordt', 'dwu', 'hastings', 'midland', 'morningside', 'mountmarty', 'nwciowa', 'waldorf'],
    schoolNames: {
      'Briar Cliff (IA)': 'briarcliff', 'College of Saint Mary (NE)': 'csm', 'Concordia (NE)': 'concordiane', 'Doane (NE)': 'doane',
      'Dordt (IA)': 'dordt', 'Dakota Wesleyan (SD)': 'dwu', Hastings: 'hastings', Midland: 'midland', Morningside: 'morningside',
      'Mount Marty': 'mountmarty', Northwestern: 'nwciowa', 'Northwestern (IA)': 'nwciowa', Waldorf: 'waldorf',
    },
  },
  {
    id: 'hbcuac', name: 'HBCU Athletic Conference', shortName: 'HBCU', abbreviation: 'HBCUAC',
    host: 'hbcuac.org', region: 'Texas · Louisiana · Alabama · Mississippi · and more', colorHex: '5E2750', timeZone: 'America/Chicago',
    platform: 'presto', prestoSports: PRESTO_NO_FOOTBALL,
    fullMembers: ['dillard', 'fisk', 'hustontillotson', 'jarvis', 'oakwood', 'paulquinn', 'philandersmith', 'rust', 'stillman', 'suno', 'talladega', 'tougaloo', 'uvi', 'voorhees', 'wilberforce', 'wiley'],
    schoolNames: {
      'Dillard (LA)': 'dillard', 'Fisk (TN)': 'fisk', 'Huston-Tillotson': 'hustontillotson', 'Jarvis Christian': 'jarvis',
      'Oakwood (AL)': 'oakwood', 'Paul Quinn': 'paulquinn', 'Philander Smith (AR)': 'philandersmith', 'Rust (MS)': 'rust',
      Stillman: 'stillman', 'Southern University at New Orleans (LA)': 'suno', 'Talladega (AL)': 'talladega',
      Tougaloo: 'tougaloo', 'Tougaloo (MS)': 'tougaloo', 'Virgin Islands': 'uvi', 'Voorhees University': 'voorhees',
      'Wilberforce (OH)': 'wilberforce', 'Wiley (TX)': 'wiley',
    },
  },
  {
    id: 'heart', name: 'Heart of America Athletic Conference', shortName: 'Heart of America', abbreviation: 'HEART',
    host: 'heartofamericaconference.com', region: 'Missouri · Iowa · Kansas · Nebraska', colorHex: 'C8102E', timeZone: 'America/Chicago',
    platform: 'presto', prestoSports: PRESTO_TEAM,
    fullMembers: ['baker', 'benedictineks', 'centralmethodist', 'clarke', 'culverstockton', 'graceland', 'grandview', 'mnu', 'mobap', 'movalley', 'mountmercy', 'parkmo', 'perustate', 'stambrose', 'williampenn', 'williamwoods'],
    schoolNames: {
      'Baker (KS)': 'baker', 'Benedictine (KS)': 'benedictineks', 'Central Methodist (MO)': 'centralmethodist', 'Clarke (IA)': 'clarke',
      'Culver-Stockton (MO)': 'culverstockton', Graceland: 'graceland', 'Grand View': 'grandview', 'MidAmerica Nazarene': 'mnu',
      'Missouri Baptist': 'mobap', 'Missouri Valley': 'movalley', 'Mount Mercy': 'mountmercy', Park: 'parkmo',
      'Peru State': 'perustate', 'St. Ambrose (IA)': 'stambrose', 'William Penn (IA)': 'williampenn', 'William Woods (MO)': 'williamwoods',
    },
  },
  {
    id: 'redriver', name: 'Red River Athletic Conference', shortName: 'Red River', abbreviation: 'RRAC',
    host: 'redriverconference.com', region: 'Texas · Louisiana · New Mexico', colorHex: '9B2335', timeZone: 'America/Chicago',
    platform: 'presto', prestoSports: PRESTO_NO_FOOTBALL,
    fullMembers: ['lcu', 'lsua', 'lsus', 'northamerican', 'ollu', 'southwest', 'tamusa', 'tamut', 'tamuv', 'texascollege', 'untdallas'],
    schoolNames: {
      'Louisiana Christian': 'lcu', 'LSU Alexandria': 'lsua', 'LSU Shreveport': 'lsus', 'North American': 'northamerican',
      'Our Lady of the Lake': 'ollu', Southwest: 'southwest', 'Texas A&M University- San Antonio': 'tamusa',
      'Texas A&M  Texarkana': 'tamut', 'Texas A&M Texarkana': 'tamut', 'A&M-Victoria': 'tamuv', 'Texas College': 'texascollege',
      'UNT Dallas': 'untdallas',
    },
  },
  {
    id: 'whac', name: 'Wolverine-Hoosier Athletic Conference', shortName: 'Wolverine-Hoosier', abbreviation: 'WHAC',
    host: 'whac.net', region: 'Michigan · Ohio · Indiana', colorHex: '00274C', timeZone: 'America/Detroit',
    platform: 'presto', prestoSports: PRESTO_TEAM,
    fullMembers: ['aquinas', 'cleary', 'cornerstone', 'defiance', 'indianatech', 'ltu', 'madonna', 'rochesterchristian', 'umd', 'unoh'],
    schoolNames: {
      'Aquinas (MI)': 'aquinas', 'Cleary (MI)': 'cleary', 'Cleary (Mich.)': 'cleary', 'Cornerstone (MI)': 'cornerstone',
      'Defiance College (OH)': 'defiance', 'Indiana Tech': 'indianatech', 'Lawrence Tech': 'ltu', Madonna: 'madonna',
      'Rochester Christian (Mich.)': 'rochesterchristian', 'Michigan-Dearborn': 'umd', 'Northwestern Ohio': 'unoh',
    },
  },
];

