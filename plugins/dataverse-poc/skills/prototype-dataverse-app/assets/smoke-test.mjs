// Smoke test of the static POC build (dist/*.html) with Playwright: navigation, views, record form, simulation badges, console errors.
import { readdirSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { chromium } from 'playwright-core';

const pocDir = resolve(fileURLToPath(new URL('..', import.meta.url)));
const distDir = join(pocDir, 'dist');
const failures = [];
const warnings = [];

async function launch() {
    for (const channel of ['msedge', 'chrome', undefined]) {
        try {
            return await chromium.launch({ channel });
        } catch {
            // try the next channel
        }
    }
    throw new Error('Nessun browser disponibile: installare Edge o Chrome, oppure eseguire "npx playwright install chromium".');
}

const click = (page, selector) => page.evaluate((s) => {
    const el = document.querySelector(s);
    if (el) el.click();
    return Boolean(el);
}, selector);

async function testPage(browser, file) {
    const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });
    const errors = [];
    page.on('pageerror', (e) => errors.push(e.message));
    page.on('console', (m) => { if (m.type() === 'error') errors.push(m.text()); });

    await page.goto(pathToFileURL(join(distDir, file)).href);
    await page.waitForSelector('[data-nav]', { timeout: 10000 }).catch(() => {});

    const layout = await page.evaluate(() => {
        const config = window.POC_MODEL?.config;
        if (config?.appType !== 'model-driven') return null;
        return {
            workspace: config.customerServiceWorkspace === true,
            mainApp: config.application?.logicalName,
            strip: Boolean(document.querySelector('.tabstrip')),
            height: getComputedStyle(document.documentElement).getPropertyValue('--tabstrip-h').trim(),
        };
    });
    if (layout && (layout.strip !== layout.workspace || layout.height !== (layout.workspace ? '40px' : '0px'))) {
        failures.push(`${file}: layout di sessione iniziale non coerente con customerServiceWorkspace`);
    }

    const listOptions = (menu, option) => page.evaluate(async ([m, o]) => {
        const button = document.querySelector(m);
        if (!button) return [null];
        button.click();
        await new Promise((r) => setTimeout(r, 50));
        const list = [...document.querySelectorAll(o)].map((e) => e.getAttribute(o.slice(1, -1)));
        if (document.querySelector(m)) document.querySelector(m).click();
        return list.length ? list : [null];
    }, [menu, option]);
    const select = async (menu, option, value) => {
        if (!value) return;
        await click(page, menu);
        await click(page, `[${option}="${value}"]`);
        await page.waitForTimeout(50);
    };

    // Scope = app model-driven x area x persona Power Pages (ogni dimensione vale [null] se assente).
    const scopes = [];
    for (const app of await listOptions('[data-app-menu]', '[data-app-select]')) {
        await select('[data-app-menu]', 'data-app-select', app);
        for (const area of await listOptions('[data-area-menu]', '[data-area-select]')) {
            for (const persona of await listOptions('[data-persona-menu]', '[data-persona-select]')) scopes.push({ app, area, persona });
        }
    }
    const enter = async ({ app, area, persona }) => {
        await select('[data-app-menu]', 'data-app-select', app);
        await select('[data-area-menu]', 'data-area-select', area);
        await select('[data-persona-menu]', 'data-persona-select', persona);
    };

    const screens = new Set();
    const visited = new Set();
    let simFrames = 0;
    let recordTarget = null;

    for (const scope of scopes) {
        await enter(scope);
        const navs = await page.evaluate(() => [...new Set([...document.querySelectorAll('[data-nav]')].map((e) => e.getAttribute('data-nav')))]);
        for (const nav of navs) {
            const key = `${scope.persona ?? ''}|${nav}`;
            if (visited.has(key)) continue;
            visited.add(key);
            await click(page, `[data-nav="${nav}"]`);
            await page.waitForTimeout(80);
            const info = await page.evaluate(() => ({
                text: document.body.innerText.length,
                missing: [...document.querySelectorAll('.grid-empty')].map((e) => e.textContent).filter((t) => /non ancora reso|not rendered yet/i.test(t)),
                sims: document.querySelectorAll('.sim-frame').length,
                record: Boolean(document.querySelector('tr[data-open]')),
            }));
            screens.add(nav);
            simFrames += info.sims;
            if (!info.text) failures.push(`${file} · ${nav}: schermata vuota`);
            info.missing.forEach((m) => warnings.push(`${file} · ${nav}: ${m.trim()}`));
            if (info.record && !recordTarget) recordTarget = { ...scope, nav };
        }
    }

    if (!screens.size) failures.push(`${file}: nessuna voce di navigazione [data-nav]`);

    if (recordTarget) {
        await enter(recordTarget);
        await click(page, `[data-nav="${recordTarget.nav}"]`);
        await click(page, 'tr[data-open]');
        await page.waitForTimeout(80);
        const form = await page.evaluate(() => ({
            ok: Boolean(document.querySelector('.form-tabs, [data-form-tab]')),
            sims: document.querySelectorAll('.sim-frame').length,
            strip: Boolean(document.querySelector('.tabstrip')),
            tabs: document.querySelectorAll('.tabstrip .tab').length,
            height: getComputedStyle(document.documentElement).getPropertyValue('--tabstrip-h').trim(),
        }));
        if (!form.ok) failures.push(`${file}: il record aperto da "${recordTarget.nav}" non mostra un modulo`);
        if (layout) {
            const workspace = layout.workspace && (!recordTarget.app || recordTarget.app === layout.mainApp);
            if (form.strip !== workspace || form.height !== (workspace ? '40px' : '0px') || (workspace && form.tabs < 2)) {
                failures.push(`${file}: layout di sessione non coerente dopo l'apertura del record`);
            }
        }
        simFrames += form.sims;
    } else {
        warnings.push(`${file}: nessuna vista con righe cliccabili`);
    }

    // Le code app non ospitano PCF ne generative page: l'assenza di simulazioni e attesa.
    const modelDriven = await page.evaluate(() => Boolean(document.querySelector('.mda-header')));
    if (!simFrames && modelDriven) warnings.push(`${file}: nessun componente con contrassegno di simulazione (.sim-frame)`);
    errors.forEach((e) => failures.push(`${file}: errore console · ${e}`));

    console.log(`${file}: ${screens.size} schermate, ${simFrames} riquadri simulati, record ${recordTarget ? 'aperto' : 'n/d'}`);
    await page.close();
}

const files = readdirSync(distDir, { withFileTypes: true }).filter((d) => d.isFile() && d.name.endsWith('.html')).map((d) => d.name);
if (!files.length) {
    console.error('Nessun HTML in dist/: eseguire prima "npm run build".');
    process.exit(1);
}

const browser = await launch();
try {
    for (const file of files) await testPage(browser, file);
} finally {
    await browser.close();
}

warnings.forEach((w) => console.warn(`AVVISO  ${w}`));
failures.forEach((f) => console.error(`ERRORE  ${f}`));
console.log(failures.length ? `Smoke test FALLITO (${failures.length} errori)` : 'Smoke test OK');
process.exit(failures.length ? 1 : 0);
