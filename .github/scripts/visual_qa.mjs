import { chromium } from 'playwright';
import { mkdir, readFile, readdir, writeFile } from 'node:fs/promises';

const baseURL = process.env.VISUAL_QA_BASE_URL ?? 'http://127.0.0.1:4173';
const output = 'artifacts/visual-qa';
await mkdir(output, { recursive: true });

const report = {
  baseURL,
  startedAt: new Date().toISOString(),
  screens: [],
  assets: [],
  browserErrors: [],
  overflowWarnings: [],
  assertions: [],
};

async function dartFiles(directory) {
  const entries = await readdir(directory, { withFileTypes: true });
  const nested = await Promise.all(entries.map(async entry => {
    const path = `${directory}/${entry.name}`;
    if (entry.isDirectory()) return dartFiles(path);
    return entry.isFile() && path.endsWith('.dart') ? [path] : [];
  }));
  return nested.flat();
}
const sourceFiles = await dartFiles('lib');
const source = (await Promise.all(sourceFiles.map(path => readFile(path, 'utf8')))).join('\n');
const forbiddenBookingTokens = [
  'ResultsScreen',
  'BookingScreen',
  'TicketScreen',
  'TripCard',
  'sampleTrips',
  'BookingStore',
  'createBooking',
  'watchMyBookings',
  'cancelMyBooking',
  'ابحث عن رحلتك',
  'ابحث عن الرحلات',
  'إنشاء حجز تجريبي',
  'لا يصدر تذكرة',
];
const remainingBookingTokens = forbiddenBookingTokens.filter(token => source.includes(token));
if (remainingBookingTokens.length) {
  throw new Error(`Simulated booking code or route remains: ${remainingBookingTokens.join(', ')}`);
}
report.assertions.push({
  name: 'simulated-trip-search-and-booking-removed',
  passed: true,
  sourceFilesScanned: sourceFiles.length,
  checkedTokens: forbiddenBookingTokens,
});

const browser = await chromium.launch({ headless: true, args: ['--no-sandbox'] });

async function openScreen(name, width, height, language = 'ar', screen = name) {
  const page = await browser.newPage({
    viewport: { width, height },
    deviceScaleFactor: 1,
    isMobile: width < 600,
    locale: language === 'ar' ? 'ar-MA' : language,
  });

  page.on('pageerror', error => report.browserErrors.push({
    screen: name,
    type: 'pageerror',
    message: error.message,
    stack: error.stack ?? null,
  }));
  page.on('console', async message => {
    const text = message.text();
    if (message.type() === 'error') {
      const args = await Promise.all(message.args().map(async arg => {
        try {
          const value = await arg.jsonValue();
          return typeof value === 'string' ? value : JSON.stringify(value);
        } catch {
          return arg.toString();
        }
      }));
      report.browserErrors.push({ screen: name, type: 'console', message: text, location: message.location(), args });
    }
    if (/RenderFlex overflowed|A RenderBox was not laid out|Failed to load asset|Unable to load asset|Destination image failed to load/i.test(text)) {
      report.overflowWarnings.push({ screen: name, message: text, location: message.location() });
    }
  });

  const response = await page.goto(`${baseURL}/?screen=${screen}&lang=${language}`, { waitUntil: 'networkidle', timeout: 45000 });
  if (!response?.ok()) throw new Error(`${name}: web app returned HTTP ${response?.status()}`);
  await page.locator('flt-glass-pane').waitFor({ state: 'attached', timeout: 30000 });
  await page.waitForTimeout(2500);

  const canvasCount = await page.locator('canvas').count();
  if (canvasCount < 1) throw new Error(`${name}: Flutter canvas was not rendered`);

  const screenshot = `${output}/${name}.png`;
  await page.screenshot({ path: screenshot, fullPage: false });
  report.screens.push({ name, viewport: { width, height }, canvasCount, screenshot });

  return page;
}

try {
  const homeDesktop = await openScreen('home', 1440, 1000);
  await homeDesktop.screenshot({ path: `${output}/home-desktop.png`, fullPage: false });
  report.screens.push({ name: 'home-desktop', viewport: { width: 1440, height: 1000 }, screenshot: `${output}/home-desktop.png` });
  await homeDesktop.close();

  const homeEnglish = await openScreen('home-english', 390, 844, 'en', 'home');
  await homeEnglish.screenshot({ path: `${output}/home-english-title.png`, fullPage: false });
  report.screens.push({ name: 'home-english-title', viewport: { width: 390, height: 844 }, language: 'en', screenshot: `${output}/home-english-title.png` });
  await homeEnglish.close();

  const homeMobile = await openScreen('home', 390, 844);
  await homeMobile.screenshot({ path: `${output}/home-arabic-title.png`, fullPage: false });
  report.screens.push({ name: 'home-arabic-title', viewport: { width: 390, height: 844 }, language: 'ar', screenshot: `${output}/home-arabic-title.png` });
  await homeMobile.screenshot({ path: `${output}/home-mobile-full.png`, fullPage: true });
  report.screens.push({ name: 'home-mobile-full', viewport: { width: 390, height: 844 }, fullPage: true, screenshot: `${output}/home-mobile-full.png` });
  await homeMobile.mouse.move(190, 720);
  await homeMobile.mouse.wheel(0, 720);
  await homeMobile.waitForTimeout(700);
  await homeMobile.screenshot({ path: `${output}/home-dashboard-mobile.png`, fullPage: false });
  report.screens.push({ name: 'home-dashboard-mobile', viewport: { width: 390, height: 844 }, screenshot: `${output}/home-dashboard-mobile.png` });
  await homeMobile.mouse.wheel(0, 1000);
  await homeMobile.waitForTimeout(500);
  await homeMobile.close();

  const weather = await openScreen('weather-dashboard', 390, 844, 'ar', 'weather');
  await weather.screenshot({ path: `${output}/weather-dashboard-loaded.png`, fullPage: false });
  report.screens.push({ name: 'weather-dashboard-loaded', screenshot: `${output}/weather-dashboard-loaded.png` });
  await weather.screenshot({ path: `${output}/weather-dashboard-full.png`, fullPage: true });
  report.screens.push({ name: 'weather-dashboard-full', fullPage: true, screenshot: `${output}/weather-dashboard-full.png` });
  await weather.screenshot({ path: `${output}/news-ticker-arabic-frame-1.png`, fullPage: false });
  report.screens.push({ name: 'news-ticker-arabic-frame-1', language: 'ar', screenshot: `${output}/news-ticker-arabic-frame-1.png` });
  await weather.waitForTimeout(2200);
  await weather.screenshot({ path: `${output}/news-ticker-arabic-frame-2.png`, fullPage: false });
  report.screens.push({ name: 'news-ticker-arabic-frame-2', language: 'ar', screenshot: `${output}/news-ticker-arabic-frame-2.png` });
  await weather.mouse.move(190, 720);
  await weather.mouse.wheel(0, 520);
  await weather.waitForTimeout(500);
  await weather.screenshot({ path: `${output}/weather-five-day-forecast.png`, fullPage: false });
  report.screens.push({ name: 'weather-five-day-forecast', screenshot: `${output}/weather-five-day-forecast.png` });
  await weather.mouse.wheel(0, 520);
  await weather.waitForTimeout(500);
  await weather.screenshot({ path: `${output}/weather-marine-fish-activity-tides.png`, fullPage: false });
  report.screens.push({ name: 'weather-marine-fish-activity-tides', screenshot: `${output}/weather-marine-fish-activity-tides.png` });
  await weather.close();

  for (const hour of [0, 6, 12, 18]) {
    const marineHour = await openScreen(`marine-hour-${hour}`, 390, 844, 'ar', `weather&hour=${hour}`);
    await marineHour.mouse.move(190, 720);
    await marineHour.mouse.wheel(0, 1040);
    await marineHour.waitForTimeout(500);
    const screenshot = `${output}/marine-hour-${hour}.png`;
    await marineHour.screenshot({ path: screenshot, fullPage: false });
    report.screens.push({ name: `marine-hour-${hour}`, selectedHourIndex: hour, fixtureMode: 'deterministic-visual-qa-only', screenshot });
    await marineHour.close();
  }
  report.assertions.push({ name: 'marine-hour-screenshots-captured', passed: true, selectedHourIndices: [0, 6, 12, 18], fixtureMode: 'deterministic-visual-qa-only' });

  const weatherEnglish = await openScreen('weather-dashboard-english', 390, 844, 'en', 'weather');
  await weatherEnglish.screenshot({ path: `${output}/news-ticker-english-frame-1.png`, fullPage: false });
  report.screens.push({ name: 'news-ticker-english-frame-1', language: 'en', screenshot: `${output}/news-ticker-english-frame-1.png` });
  await weatherEnglish.waitForTimeout(2200);
  await weatherEnglish.screenshot({ path: `${output}/news-ticker-english-frame-2.png`, fullPage: false });
  report.screens.push({ name: 'news-ticker-english-frame-2', language: 'en', screenshot: `${output}/news-ticker-english-frame-2.png` });
  await weatherEnglish.mouse.move(190, 720);
  await weatherEnglish.mouse.wheel(0, 520);
  await weatherEnglish.waitForTimeout(500);
  await weatherEnglish.screenshot({ path: `${output}/weather-forecast-map-per-card.png`, fullPage: false });
  report.screens.push({ name: 'weather-forecast-map-per-card', screenshot: `${output}/weather-forecast-map-per-card.png` });
  await weatherEnglish.mouse.wheel(0, 520);
  await weatherEnglish.waitForTimeout(500);
  await weatherEnglish.screenshot({ path: `${output}/marine-dashboard-circular-gauge.png`, fullPage: false });
  report.screens.push({ name: 'marine-dashboard-circular-gauge', screenshot: `${output}/marine-dashboard-circular-gauge.png` });
  await weatherEnglish.close();

  const dakhlaBrowserPage = await browser.newPage({
    viewport: { width: 390, height: 844 },
    deviceScaleFactor: 1,
    isMobile: true,
    locale: 'ar-MA',
  });
  try {
    await dakhlaBrowserPage.goto(`${baseURL}/?screen=weather&lang=ar&city=${encodeURIComponent('الداخلة')}`, { waitUntil: 'domcontentloaded', timeout: 45000 });
    await dakhlaBrowserPage.locator('flt-glass-pane').waitFor({ state: 'attached', timeout: 30000 });
    await dakhlaBrowserPage.waitForTimeout(1500);
    const dakhlaCanvasCount = await dakhlaBrowserPage.locator('canvas').count();
    if (dakhlaCanvasCount < 1) {
      throw new Error('Dakhla visual QA failed: Flutter canvas was not rendered for the Dakhla fixture.');
    }
    await dakhlaBrowserPage.screenshot({ path: `${output}/weather-dakhla-partial-data.png`, fullPage: true });
    report.screens.push({ name: 'weather-dakhla-partial-data', language: 'ar', city: 'الداخلة', marineFixture: 'unavailable', canvasCount: dakhlaCanvasCount, screenshot: `${output}/weather-dakhla-partial-data.png` });
    report.assertions.push({ name: 'dakhla-partial-data-screen-rendered', passed: true, city: 'الداخلة', marineFixture: 'unavailable', canvasCount: dakhlaCanvasCount });
  } finally {
    await dakhlaBrowserPage.close();
  }

  const transport = await openScreen('transport', 390, 844, 'ar', 'transport');
  await transport.screenshot({ path: `${output}/home-bookings-glow.png`, fullPage: false });
  report.screens.push({ name: 'home-bookings-glow', viewport: { width: 390, height: 844 }, screenshot: `${output}/home-bookings-glow.png` });
  await transport.close();

  const photoLibraryMobile = await openScreen('photo-library-mobile', 390, 844, 'ar', 'photo-library');
  await photoLibraryMobile.screenshot({ path: `${output}/photo-library-mobile.png`, fullPage: false });
  report.screens.push({ name: 'photo-library-mobile', viewport: { width: 390, height: 844 }, screenshot: `${output}/photo-library-mobile.png` });
  await photoLibraryMobile.close();

  const photoLibraryDesktop = await openScreen('photo-library-desktop', 1440, 1000, 'en', 'photo-library');
  await photoLibraryDesktop.screenshot({ path: `${output}/photo-library-desktop.png`, fullPage: false });
  report.screens.push({ name: 'photo-library-desktop', viewport: { width: 1440, height: 1000 }, language: 'en', screenshot: `${output}/photo-library-desktop.png` });
  await photoLibraryDesktop.close();

  const homeDiscover = await openScreen('home-discover', 390, 844, 'ar', 'home');
  await homeDiscover.mouse.move(190, 720);
  await homeDiscover.mouse.wheel(0, 2660);
  await homeDiscover.waitForTimeout(500);
  await homeDiscover.screenshot({ path: `${output}/home-discover-photo-card.png`, viewport: { width: 390, height: 844 }, fullPage: false });
  report.screens.push({ name: 'home-discover-photo-card', viewport: { width: 390, height: 844 }, screenshot: `${output}/home-discover-photo-card.png` });
  await homeDiscover.close();

  const discover = await openScreen('discover', 1440, 1000);

  for (const asset of [
    'ait_benhaddou.jpg',
    'tetouan.webp',
    'hassan_ii_mosque.jpg',
    'hassan_tower.jpg',
    'jemaa_elfna.jpg',
    'hercules_caves.jpeg',
    'cabo_negro.jpg',
    'ras_el_maa.jpg',
    'bab_boujloud.jpg',
    'cap_spartel.jpg',
    'kasbah_agadir.jpg',
    'merzouga.jpg',
    'tgv.jpg',
    'tramway.jpg',
    'airplane.jpg',
    'kaaba.jpg',
    'kaaba_2.jpg',
    'stadium_tanger.jpg',
    'stadium_tanger_outside.jpg',
    'stadium_marrakech.jpg',
    'morocco_map.svg',
  ]) {
    const url = `${baseURL}/assets/assets/images/destinations/${asset}`;
    const response = await discover.request.get(url);
    const bytes = await response.body();
    const item = {
      asset,
      status: response.status(),
      contentType: response.headers()['content-type'] ?? '',
      bytes: bytes.length,
    };
    report.assets.push(item);
    if (!response.ok() || !item.contentType.startsWith('image/') || bytes.length < 1000) {
      throw new Error(`Destination image asset missing or invalid: ${JSON.stringify(item)}`);
    }
  }

  // Capture the full Discover grid so the complete set of destination cards
  // (including all six newly connected photos) is present in the artifact.
  await discover.screenshot({
    path: `${output}/discover-all-destinations.png`,
    fullPage: true,
  });
  report.screens.push({
    name: 'discover-all-destinations',
    viewport: { width: 1440, height: 1000 },
    fullPage: true,
    screenshot: `${output}/discover-all-destinations.png`,
  });

  // Move down to the southern destinations and capture the card containing Aït Benhaddou.
  await discover.mouse.move(720, 720);
  await discover.mouse.wheel(0, 1050);
  await discover.waitForTimeout(900);
  await discover.screenshot({ path: `${output}/discover-lower-destinations.png`, fullPage: false });
  report.screens.push({
    name: 'discover-lower-destinations',
    viewport: { width: 1440, height: 1000 },
    screenshot: `${output}/discover-lower-destinations.png`,
  });
  await discover.close();

  const booking = await openScreen('booking', 390, 844);
  await booking.screenshot({ path: `${output}/booking-official-portals-fixed-mobile.png`, fullPage: false });
  report.screens.push({
    name: 'booking-official-portals-fixed-mobile',
    viewport: { width: 390, height: 844 },
    screenshot: `${output}/booking-official-portals-fixed-mobile.png`,
  });
  await booking.close();

  const bookingDesktop = await openScreen('booking', 1440, 1000);
  await bookingDesktop.screenshot({ path: `${output}/booking-official-portals-fixed-desktop.png`, fullPage: false });
  report.screens.push({
    name: 'booking-official-portals-fixed-desktop',
    viewport: { width: 1440, height: 1000 },
    screenshot: `${output}/booking-official-portals-fixed-desktop.png`,
  });
  await bookingDesktop.close();

  const fanHub = await openScreen('fan2030', 390, 844);
  await fanHub.mouse.move(190, 720);
  await fanHub.mouse.wheel(0, 620);
  await fanHub.waitForTimeout(700);
  await fanHub.screenshot({ path: `${output}/fan2030-stadiums-mobile.png`, fullPage: false });
  report.screens.push({ name: 'fan2030-stadiums-mobile', viewport: { width: 390, height: 844 }, screenshot: `${output}/fan2030-stadiums-mobile.png` });
  await fanHub.close();

  const fanHubDesktop = await openScreen('fan2030', 1440, 1000);
  await fanHubDesktop.mouse.move(700, 850);
  await fanHubDesktop.mouse.wheel(0, 620);
  await fanHubDesktop.waitForTimeout(700);
  await fanHubDesktop.screenshot({ path: `${output}/fan2030-stadiums-desktop.png`, fullPage: false });
  report.screens.push({ name: 'fan2030-stadiums-desktop', viewport: { width: 1440, height: 1000 }, screenshot: `${output}/fan2030-stadiums-desktop.png` });
  await fanHubDesktop.close();

  if (report.overflowWarnings.length) {
    throw new Error(`Flutter reported layout or asset warnings: ${JSON.stringify(report.overflowWarnings)}`);
  }
  if (report.browserErrors.length) {
    throw new Error(`Browser errors detected: ${JSON.stringify(report.browserErrors)}`);
  }

  report.result = 'passed';
  report.finishedAt = new Date().toISOString();
  await writeFile(`${output}/report.json`, JSON.stringify(report, null, 2));
  console.log(JSON.stringify(report, null, 2));
} catch (error) {
  report.result = 'failed';
  report.failure = error.message;
  report.finishedAt = new Date().toISOString();
  await writeFile(`${output}/report.json`, JSON.stringify(report, null, 2));
  console.error(JSON.stringify(report, null, 2));
  process.exitCode = 1;
} finally {
  await browser.close();
}
