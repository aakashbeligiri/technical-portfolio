const fs = require('node:fs');
const path = require('node:path');
const { chromium } = require('playwright-core');

const baseUrl = process.env.PORTFOLIO_URL || 'http://127.0.0.1:8000/';
const chromePath = process.env.CHROME_PATH || 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const wcagTags = ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'];
const errors = [];

(async () => {
  const browser = await chromium.launch({ headless: true, executablePath: chromePath });
  try {
    const context = await browser.newContext({ viewport: { width: 1280, height: 900 } });
    await context.grantPermissions(['clipboard-read', 'clipboard-write'], { origin: new URL(baseUrl).origin });
    const page = await context.newPage();
    page.on('pageerror', error => errors.push(error.message));
    page.on('console', message => { if (message.type() === 'error') errors.push(message.text()); });
    page.on('response', response => { if (response.status() >= 400) errors.push(`${response.status()} ${response.url()}`); });
    await page.goto(baseUrl, { waitUntil: 'networkidle' });
    await page.addScriptTag({ path: require.resolve('axe-core/axe.min.js') });

    const audit = async (viewport) => {
      await page.setViewportSize(viewport);
      const result = await page.evaluate(async tags => {
        const { violations, passes, incomplete } = await axe.run(document, { runOnly: { type: 'tag', values: tags } });
        return {
          violations: violations.map(v => ({ id: v.id, impact: v.impact, description: v.help, nodes: v.nodes.map(n => ({ target: n.target, summary: n.failureSummary })) })),
          passes: passes.length,
          incomplete: incomplete.length
        };
      }, wcagTags);
      return { viewport, ...result };
    };

    const desktop = await audit({ width: 1280, height: 900 });
    await page.keyboard.press('Tab');
    const skipLinkFocused = await page.evaluate(() => document.activeElement.matches('a.skip'));
    await page.getByLabel('Search employees').fill('Morgan');
    const searchWorks = (await page.locator('#resultstatus').innerText()).includes('1 employees shown');
    await page.getByLabel('Search employees').fill('');
    await page.getByLabel('Department', { exact: true }).selectOption('Operations');
    const filterWorks = (await page.locator('#resultstatus').innerText()).includes('2 employees shown');
    await page.getByRole('button', { name: 'Run sample validation' }).click();
    const etlWorks = (await page.locator('#etlstatus').innerText()).includes('2 accepted, 2 rejected');
    await page.getByRole('button', { name: 'Validate form' }).click();
    const formFocusWorks = await page.evaluate(() => document.activeElement.id === 'fullName');
    const errorsAnnounced = (await page.locator('#formstatus').innerText()).includes('Please correct');
    const ariaInvalidWorks = await page.locator('#fullName').getAttribute('aria-invalid') === 'true';
    await page.getByRole('button', { name: 'Copy SQL' }).click();
    await page.waitForFunction(() => document.querySelector('.copy')?.textContent !== 'Copy SQL', { timeout: 2500 });
    const copyWorks = (await page.getByRole('button', { name: 'Copied' }).count()) === 1;
    const mobile = await audit({ width: 375, height: 812 });
    const reflows = await page.evaluate(() => document.documentElement.scrollWidth <= document.documentElement.clientWidth);
    const requiredDownloads = [
      'samples/sql/employee-benchmark-setup.sql', 'samples/ssrs/EmployeeDetails.rdl',
      'samples/ssrs/DepartmentSalarySummary.rdl', 'samples/ssrs/AttendanceSummary.rdl',
      'samples/dotnet/EmployeeDemo.Api/Program.cs', 'data/employees-rejected.csv'
    ];
    const downloads = {};
    for (const file of requiredDownloads) downloads[file] = (await page.request.get(new URL(file, baseUrl).toString())).status() === 200;
    const localLinks = await page.locator('a[href]').evaluateAll(anchors => anchors.map(a => a.href).filter(href => {
      const url = new URL(href);
      return ['http:', 'https:'].includes(url.protocol) && url.origin === location.origin;
    }));
    const linkStatuses = await Promise.all([...new Set(localLinks)].map(async href => ({ href, status: (await page.request.get(href)).status() })));
    const report = {
      url: baseUrl,
      generatedAtUtc: new Date().toISOString(),
      axeCoreVersion: require('axe-core/package.json').version,
      wcagTags,
      desktop,
      mobile,
      interactions: { skipLinkFocused, searchWorks, filterWorks, etlWorks, formFocusWorks, errorsAnnounced, ariaInvalidWorks, copyWorks, reflows },
      downloads,
      localLinkCount: linkStatuses.length,
      brokenLocalLinks: linkStatuses.filter(x => x.status >= 400),
      browserErrors: errors
    };
    const out = path.join(__dirname, 'results.json');
    fs.writeFileSync(out, JSON.stringify(report, null, 2) + '\n');
    console.log(JSON.stringify(report, null, 2));
    const failed = desktop.violations.length || mobile.violations.length || Object.values(report.interactions).some(v => !v) || Object.values(downloads).some(v => !v) || report.brokenLocalLinks.length || errors.length;
    if (failed) process.exitCode = 1;
    await context.close();
  } finally {
    await browser.close();
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
