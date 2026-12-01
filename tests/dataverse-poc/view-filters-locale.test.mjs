// Renderer 2.2.0: view/component filter and sort, KPI order, countLabel, language and formats, breadcrumb, favicon.
// The renderer runs in a VM with a minimal DOM (no npm dependencies). The validator test needs npm (SKIP_E2E=1 skips it).
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import test from 'node:test';
import { runInNewContext } from 'node:vm';

const plugin = resolve(import.meta.dirname, '../../plugins/dataverse-poc');
const assets = join(plugin, 'skills', 'prototype-dataverse-app', 'assets');
const shellSource = readFileSync(join(assets, 'mda-shell.js'), 'utf8');
const appSource = readFileSync(join(assets, 'poc-template', 'app', 'poc-app.js'), 'utf8');

const STATUS = [{ value: 1, label: 'Open' }, { value: 2, label: 'Won' }, { value: 3, label: 'Lost' }];
// Record order on purpose: the first status in the data (Won) is not the first option (Open).
const ORDERS = [
    { tst_orderid: 'o2', tst_name: 'Bravo', tst_amount: 16550, tst_status: 2, tst_date: '2026-10-01' },
    { tst_orderid: 'o1', tst_name: 'Alpha', tst_amount: 1200.5, tst_status: 1, tst_date: '2026-11-22' },
    { tst_orderid: 'o3', tst_name: 'Charlie', tst_amount: 300, tst_status: 1, tst_date: '2026-12-05' },
    { tst_orderid: 'o4', tst_name: 'Delta', tst_amount: null, tst_status: 3, tst_date: '2026-09-15' },
];

function model(config = {}, view = {}) {
    const fields = [
        { logicalName: 'tst_name', displayName: 'Name', control: 'text' },
        { logicalName: 'tst_amount', displayName: 'Amount', control: 'money' },
        { logicalName: 'tst_date', displayName: 'Date', control: 'datetime', dataverse: { format: 'DateOnly' } },
        { logicalName: 'tst_status', displayName: 'Status', control: 'choice', dataverse: { choice: STATUS } },
    ];
    return {
        config: {
            appType: 'model-driven',
            application: { logicalName: 'tst_app', displayName: 'Contoso Orders' },
            naming: { prefix: 'tst_' },
            entities: [
                { logicalName: 'tst_dash', pageType: 'dashboard' },
                { logicalName: 'tst_orders_view', pageType: 'view' },
                { logicalName: 'tst_order_form', pageType: 'form' },
            ],
            navigation: { areas: [{ logicalName: 'tst_area', displayName: 'Sales', groups: [{ displayName: 'Work', items: ['tst_dash', 'tst_orders_view'] }] }] },
            demoPath: ['tst_orders_view'],
            ...config,
        },
        entities: {
            tst_dash: { entity: { logicalName: 'tst_dash', displayName: 'Order Dashboard', pageType: 'dashboard' },
                sections: [{ logicalName: 'tst_dash_kpis', displayName: 'KPIs', components: ['tst_kpi_status', 'tst_kpi_open', 'tst_top_order'] }] },
            tst_orders_view: { entity: { logicalName: 'tst_orders_view', displayName: 'Big Orders', pageType: 'view', dataset: 'tst_orders',
                targetForm: 'tst_order_form', columns: ['tst_name', 'tst_amount', 'tst_date', 'tst_status'],
                filter: ['tst_status in [1, 2]', 'tst_amount gt 500'], sort: 'tst_amount desc', ...view } },
            tst_order_form: { entity: { logicalName: 'tst_order_form', displayName: 'Order', pageType: 'form' },
                sections: [{ logicalName: 'tst_order_main', displayName: 'Order', fields }] },
        },
        components: {
            tst_kpi_status: { logicalName: 'tst_kpi_status', displayName: 'By status', type: 'kpi', bindings: { dataset: 'tst_orders', groupBy: 'tst_status' } },
            tst_kpi_open: { logicalName: 'tst_kpi_open', displayName: 'Open', type: 'kpi',
                bindings: { dataset: 'tst_orders', filter: 'tst_status eq 1', countLabel: 'Open orders', sumField: 'tst_amount', sumLabel: 'Open amount' } },
            tst_top_order: { logicalName: 'tst_top_order', displayName: 'Top order', type: 'generative-page', simulation: { fidelity: 'wireframe', note: 'Simulated.' },
                bindings: { dataset: 'tst_orders', sort: 'tst_amount desc', limit: 1, fields: ['tst_name'], targetForm: 'tst_order_form' } },
        },
        definitions: {},
        data: { tst_orders: { logicalName: 'tst_orders', displayName: 'Orders', keyField: 'tst_orderid', primaryField: 'tst_name', records: structuredClone(ORDERS) } },
    };
}

// Loads mda-shell.js + poc-app.js on a minimal DOM and returns the rendered HTML plus a click helper.
function render(pocModel) {
    const listeners = {};
    const icons = [];
    const app = { innerHTML: '', style: {} };
    const document = {
        readyState: 'complete',
        documentElement: { lang: '', style: { setProperty() {} } },
        head: { appendChild: (el) => icons.push(el) },
        body: app,
        activeElement: null,
        getElementById: () => app,
        querySelector: () => null,
        querySelectorAll: () => [],
        createElement: () => ({}),
        addEventListener: (type, fn) => { (listeners[type] ??= []).push(fn); },
    };
    const window = { POC_MODEL: pocModel, document, scrollTo() {} };
    const context = { window, document, console, setTimeout: (fn) => fn() };
    runInNewContext(shellSource, context);
    runInNewContext(appSource, context);
    // Simulates a click on a row that opens `screen`/`key` (data-open), as the grid and subgrid rows do.
    const openRecord = (screen, key) => {
        const attrs = { 'data-open': screen, 'data-key': key };
        const opener = { getAttribute: (n) => attrs[n], hasAttribute: (n) => n in attrs, closest: () => null };
        const event = { target: { closest: (s) => (s === '[data-open]' ? opener : null) }, preventDefault() {}, stopPropagation() {} };
        listeners.click.forEach((fn) => fn(event));
    };
    return { html: () => app.innerHTML, document, icons, openRecord };
}

const gridNames = (html) => [...html.matchAll(/<td class="primary"><a href="#">([^<]*)<\/a>/g)].map((m) => m[1]);
const tiles = (html) => [...html.matchAll(/<div class="v">([^<]*)<\/div><div class="k">([^<]*)<\/div>/g)].map((m) => `${m[2]}=${m[1]}`);

test('view applies filter and sort, with English chrome and en-US formats', () => {
    const page = render(model({ language: 'en', locale: 'en-US', currency: 'USD' }));
    const html = page.html();
    assert.deepEqual(gridNames(html), ['Bravo', 'Alpha'], 'filter keeps Open/Won above 500, sort by amount desc');
    assert.match(html, /<div class="sub">2 records<\/div>/);
    assert.match(html, /\$16,550\.00/);
    assert.match(html, /11\/22\/2026/, 'date-only value keeps its day in every time zone');
    assert.match(html, />Won</);
    for (const text of ['New', 'Refresh', 'Export to Excel', 'Search records', 'Filter by keyword', 'Prototype']) assert.ok(html.includes(text), text);
    assert.doesNotMatch(html, /Nuovo|Aggiorna|Cerca record/);
    assert.equal(page.document.documentElement.lang, 'en');
    assert.equal(page.icons[0]?.href, 'data:,', 'empty favicon avoids the /favicon.ico request');
});

test('without language keys the 2.1.0 Italian defaults stay', () => {
    const html = render(model()).html();
    assert.match(html, /<div class="sub">2 record<\/div>/);
    assert.match(html, /16\.550,00\s€/u);
    assert.match(html, /22\/11\/2026/);
    for (const text of ['Nuovo', 'Aggiorna', 'Cerca record', 'Prototipo']) assert.ok(html.includes(text), text);
});

test('views without filter or sort list the whole dataset in data order', () => {
    const html = render(model({}, { filter: undefined, sort: undefined })).html();
    assert.deepEqual(gridNames(html), ['Bravo', 'Alpha', 'Charlie', 'Delta']);
});

test('filter grammar: object, not-in, null, not-null and blanks last in sort', () => {
    for (const [filter, sort, expected] of [
        [{ tst_status: [1, 3] }, 'tst_name asc', ['Alpha', 'Charlie', 'Delta']],
        ['tst_status not-in [1]', 'tst_amount asc', ['Bravo', 'Delta']],
        ['tst_amount null', undefined, ['Delta']],
        [['tst_amount not-null', 'tst_date ge 2026-11-01'], ['tst_date desc'], ['Charlie', 'Alpha']],
        [undefined, 'tst_amount asc', ['Charlie', 'Alpha', 'Bravo', 'Delta']],
    ]) {
        const html = render(model({}, { filter, sort })).html();
        assert.deepEqual(gridNames(html), expected, JSON.stringify({ filter, sort }));
    }
});

test('KPI tiles follow the choice order, honour filter and countLabel; generative page sorts before limit', () => {
    const html = render(model({ language: 'en', demoPath: ['tst_dash'] })).html();
    assert.deepEqual(tiles(html).slice(0, 5), ['Open=2', 'Won=1', 'Lost=1', 'Open orders=2', 'Open amount=1,500.5']);
    assert.deepEqual(gridNames(html), ['Bravo']);
    assert.match(html, /Set as default/);
});

test('form breadcrumb points to the screen the record was opened from', () => {
    const page = render(model({ language: 'en', demoPath: ['tst_dash'] }));
    page.openRecord('tst_order_form', 'o1');
    assert.match(page.html(), /<div class="crumb"><a data-nav="tst_dash">Order Dashboard<\/a> › Order<\/div>/);
    const fromView = render(model({ language: 'en' }));
    fromView.openRecord('tst_order_form', 'o2');
    assert.match(fromView.html(), /<div class="crumb"><a data-nav="tst_orders_view">Big Orders<\/a> › Order<\/div>/);
    assert.match(fromView.html(), /Save &amp; Close/);
});

test('validator rejects bad filter, sort and locale keys; the static build gets the page language', {
    skip: process.env.SKIP_E2E === '1',
    timeout: 300000,
}, (t) => {
    const dir = mkdtempSync(join(tmpdir(), 'poc-filters-'));
    t.after(() => rmSync(dir, { recursive: true, force: true }));
    const root = join(dir, 'poc');
    const init = spawnSync(process.execPath, [
        join(plugin, 'scripts', 'poc-init.mjs'), '--root', root, '--app-type', 'model-driven', '--prefix', 'tst_', '--name', 'Test App', '--no-check', '--json',
    ], { encoding: 'utf8' });
    assert.equal(init.status, 0, init.stdout + init.stderr);

    const yaml = createRequire(join(root, 'package.json'))('js-yaml');
    const indexFile = join(root, 'config', 'index.yaml');
    const viewFile = join(root, 'config', 'entities', 'tst_richiesta_view.yaml');
    const kpiFile = join(root, 'config', 'components', 'tst_richieste_per_stato.yaml');
    const [index, view, kpi] = [indexFile, viewFile, kpiFile].map((f) => yaml.load(readFileSync(f, 'utf8')));
    const write = (file, doc) => writeFileSync(file, yaml.dump(doc, { lineWidth: -1 }));
    const run = (script) => spawnSync(process.execPath, [join(root, 'scripts', script), '--json'], { encoding: 'utf8' });

    write(viewFile, { ...view, entity: { ...view.entity, filter: ['tst_stato eq', 'tst_nonexistent eq 1', 'tst_stato between 1'], sort: 'tst_importo sideways' } });
    write(kpiFile, { ...kpi, bindings: { ...kpi.bindings, filter: 'tst_stato in 10', countLabel: 3 } });
    write(indexFile, { ...index, locale: 'not a locale!', currency: 'euro', favicon: 42 });
    const bad = run('validate-poc-config.mjs');
    assert.equal(bad.status, 1, bad.stdout + bad.stderr);
    const errors = JSON.parse(bad.stdout).errors.join('\n');
    for (const message of [
        /filter "tst_stato eq" senza valore/,
        /filter sulla colonna "tst_nonexistent" assente dai record di tst_richieste/,
        /filter "tst_stato between 1" non valido/,
        /sort "tst_importo sideways" non valido/,
        /filter "tst_stato in 10": in vuole una lista/,
        /countLabel deve essere un testo/,
        /locale "not a locale!" non valido/,
        /currency "euro" non valida/,
        /favicon deve essere/,
    ]) assert.match(errors, message);

    write(viewFile, { ...view, entity: { ...view.entity, filter: ['tst_stato in [10, 20]', 'tst_importo gt 0'], sort: ['tst_importo desc', 'tst_titolo'] } });
    write(kpiFile, { ...kpi, bindings: { ...kpi.bindings, filter: { tst_priorita: [2, 3] }, countLabel: 'Requests' } });
    write(indexFile, { ...index, language: 'en', locale: 'en-US', currency: 'EUR', favicon: { text: 'T', background: '#000000' } });
    for (const script of ['validate-poc-config.mjs', 'prepare-runtime-poc.mjs', 'build-static-poc.mjs']) {
        const result = run(script);
        assert.equal(result.status, 0, `${script}: ${result.stdout}${result.stderr}`);
    }
    assert.match(readFileSync(join(root, 'dist', 'tst_test_app.html'), 'utf8'), /<html lang="en">/);
    assert.match(readFileSync(join(root, 'poc-runtime.html'), 'utf8'), /<html lang="en">/);
});
