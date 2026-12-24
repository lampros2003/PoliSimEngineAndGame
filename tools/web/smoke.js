#!/usr/bin/env node
// Plays the web build in a browser with no window, as a player would: the 2017 game started, its
// pledges made, months run, a card opened, a search typed, the game saved, the page loaded again
// and the save loaded. It fails on any error in the browser's console, on a step that never
// comes, and on one that takes longer than its budget or stands the page still for too long.
//
//     node tools/web/smoke.js dist/web [--side=Labour] [--shots=DIR] [--year] [--pages]
//
// --side names the game in the start screen's list (Conservatives without it). --shots keeps a
// picture of each step. --year also runs months until a year has passed.
// --pages serves the folder as GitHub Pages does, without the two headers the game needs: for
// the folder tools/web/make_site.py makes. It needs Playwright with its Chromium.
//
// The page is one canvas, so the game itself says what it shows: client/scripts/web_probe.gd.
'use strict';
const fs = require('fs');
const http = require('http');
const path = require('path');
const { chromium } = require('playwright');

const args = process.argv.slice(2);
const option = (name, fallback = '') => {
	const found = args.find((a) => a === `--${name}` || a.startsWith(`--${name}=`));
	return found === undefined ? fallback : found.slice(name.length + 3) || 'yes';
};
const folder = path.resolve(args.find((a) => !a.startsWith('--')) || 'dist/web');
const shots = option('shots');
const pages = option('pages') !== '';

// The most each step may take, in seconds: three times and more what a machine of four cores with
// no graphics card takes, so only a step that has become far slower fails.
const BUDGET = {
	'page to start screen': 25, 'New game to pledges': 15, 'pledges to board': 10, 'month': 8,
	'card': 4, 'search': 6, 'save': 6, 'page again to start screen': 25, 'load': 15, 'year': 60,
};
// The longest the page may stand still in a step, in seconds: about three times what the slowest
// takes on such a machine. The page's own loading is left out.
const STILL = 1;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.png': 'image/png' };

function serve() {
	const server = http.createServer((req, res) => {
		const name = path.normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname));
		const file = path.join(folder, name === '/' ? 'index.html' : name);
		if (!file.startsWith(folder + path.sep) || !fs.existsSync(file)) {
			res.writeHead(404).end();
			return;
		}
		const head = { 'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream', 'Content-Length': fs.statSync(file).size };
		if (!pages) {
			head['Cross-Origin-Opener-Policy'] = 'same-origin';
			head['Cross-Origin-Embedder-Policy'] = 'require-corp';
		}
		res.writeHead(200, head);
		fs.createReadStream(file).pipe(res);
	});
	return new Promise((resolve) => server.listen(0, '127.0.0.1', () => resolve(server)));
}

async function main() {
	const server = await serve();
	// Chromium draws WebGL without a graphics card only when it is told to.
	const browser = await chromium.launch({ args: ['--enable-unsafe-swiftshader'] });
	try {
		await play(browser, `http://127.0.0.1:${server.address().port}/index.html?probe`);
	} finally {
		await browser.close();
		server.close();
	}
}

async function play(browser, address) {
	const page = await browser.newPage({ viewport: { width: 1366, height: 768 }, deviceScaleFactor: 1 });
	const errors = [];
	page.on('console', (m) => {
		if (m.type() === 'error') errors.push(m.text());
	});
	page.on('pageerror', (e) => errors.push(String(e)));
	try {
		await steps(page, address);
		if (errors.length > 0) throw new Error('the console has errors');
		console.log('web smoke test passed');
	} catch (e) {
		for (const text of errors) console.error(`console: ${text}`);
		if (shots) {
			fs.mkdirSync(shots, { recursive: true });
			await page.screenshot({ path: path.join(shots, 'failed.png') }).catch(() => {});
		}
		throw e;
	}
}

async function steps(page, address) {
	// The longest time the page drew nothing: while it lasts, no click is seen.
	await page.addInitScript(() => {
		window.longest = 0;
		let last = performance.now();
		const tick = () => {
			const now = performance.now();
			window.longest = Math.max(window.longest, now - last);
			last = now;
			requestAnimationFrame(tick);
		};
		requestAnimationFrame(tick);
	});
	const slow = [];
	let picture = 0;

	// What the game shows, once `ready` (a function of it) holds; and where everything on it is.
	const places = async () => JSON.parse(await page.evaluate(() => window.polisimLook(true)));
	const until = (ready, seconds = 120) => page.waitForFunction((words) => {
		if (!window.polisimLook) return false;
		const now = JSON.parse(window.polisimLook());
		return eval(words)(now) ? now : false;
	}, String(ready), { polling: 'raf', timeout: seconds * 1000 }).then((h) => h.jsonValue());
	// Does `act`, waits until `ready` holds and two more frames are drawn, and says how long it took.
	const step = async (name, act, ready, label = name) => {
		await page.evaluate(() => { window.longest = 0; }).catch(() => {});
		const from = Date.now();
		await act();
		await until(ready, BUDGET[name] * 3);
		const longest = await page.evaluate(() => new Promise((done) => {
			requestAnimationFrame(() => requestAnimationFrame(() => done(window.longest)));
		}));
		const took = (Date.now() - from) / 1000;
		console.log(`${label.padEnd(28)} ${took.toFixed(2).padStart(6)} s   longest still ${(longest / 1000).toFixed(2)} s`);
		if (took > BUDGET[name]) slow.push(`${name}: ${took.toFixed(1)} s, over ${BUDGET[name]}`);
		if (longest > STILL * 1000 && !name.startsWith('page')) slow.push(`${name}: the page stood still for ${(longest / 1000).toFixed(1)} s, over ${STILL}`);
		if (shots) {
			await page.waitForTimeout(600);  // what grows or fades has done so
			fs.mkdirSync(shots, { recursive: true });
			await page.screenshot({ path: path.join(shots, `${String(++picture).padStart(2, '0')}-${label.replace(/ /g, '-')}.png`) });
		}
	};
	const press = async (find) => {
		for (let i = 0; i < 100; i++) {
			const button = (await places()).buttons.find((b) => !b.off && find(b));
			if (button !== undefined) return page.mouse.click(button.x, button.y);
			await page.waitForTimeout(100);
		}
		throw new Error(`no button to press: ${find}`);
	};
	const named = (name) => press((b) => b.name === name);

	await step('page to start screen', () => page.goto(address), (now) => now.start);
	// The list of games opens on the one chosen; the arrow goes down it.
	const wanted = new RegExp(option('side', 'Conservatives'));
	const choose = async () => {
		for (let i = 0; i < 6; i++) {
			if (wanted.test((await places()).buttons.find((b) => b.name === 'scenario_choice').text)) return;
			await named('scenario_choice');
			await page.waitForTimeout(300);
			for (let k = 0; k < i + 2; k++) await page.keyboard.press('ArrowDown', { delay: 60 });
			await page.keyboard.press('Enter', { delay: 60 });
			await page.waitForTimeout(300);
		}
		throw new Error(`no game named ${wanted} in the list`);
	};
	const board = (now) => now.started && !now.busy && !now.pledges;
	const month = async () => (await until((now) => !now.busy)).month;
	// Every question waiting is given its first answer.
	const answer = async () => {
		for (let i = 0; i < 20; i++) {
			await page.waitForTimeout(500);
			const now = await until((seen) => !seen.busy);
			if (now.question !== '') {
				await press((b) => b.answers);
			} else if (now.sheet) {
				await page.keyboard.press('Escape', { delay: 60 });  // election night, say
			} else if (now.waits) {
				await named('advance_1');  // it puts the question again
			} else {
				return;
			}
		}
		throw new Error('the questions do not end');
	};

	await choose();
	await step('New game to pledges', () => named('new_game'), (now) => now.pledges);
	const offered = (await places()).buttons.filter((b) => b.name.startsWith('pledge_'));
	for (const p of offered.slice(0, 3)) {
		await page.mouse.click(p.x, p.y);
	}
	await step('pledges to board', () => named('make_pledges'), board);
	await answer();
	await step('month', () => named('advance_1'), (now) => !now.busy && now.month > 1);
	await answer();
	await until((now) => now.ahead, 60);  // the engine has run on to the next election
	const shut = async () => {
		await page.keyboard.press('Escape', { delay: 60 });
		await until((now) => now.popup === '' && now.found === 0, 10);
		await page.waitForTimeout(400);
	};
	await shut();
	await step('card', async () => {
		const [x, y] = (await places()).nodes['policy:income_tax'];
		await page.mouse.click(x, y);
	}, (now) => now.popup === 'policy');
	await shut();
	await page.keyboard.press('/', { delay: 60 });
	await step('search', () => page.keyboard.type('hospital'), (now) => now.found > 0);
	await shut();
	await shut();

	const saved = await month();
	await step('save', async () => {
		await named('menu');
		await page.waitForTimeout(200);
		await page.keyboard.press('ArrowDown', { delay: 60 });
		await page.keyboard.press('Enter', { delay: 60 });
	}, (now) => now.notice.includes('Game saved'));
	await step('page again to start screen', () => page.reload(), (now) => now.start);
	await choose();
	await step('load', () => named('continue_game'), (now) => now.started && !now.busy && now.month > 0);
	if (await month() !== saved) throw new Error(`saved at month ${saved}, loaded at month ${await month()}`);
	await answer();
	await step('month', () => named('advance_1'), `(now) => !now.busy && now.month > ${saved}`, 'month after the load');

	// A year, a press of the Year button for each run of months: a question ends the run. The
	// time is the months' own, without the answers.
	if (option('year')) {
		const last = await month() + 12;
		let took = 0;
		while (await month() < last) {
			await answer();
			await shut();
			const from = await month();
			const began = Date.now();
			await press((b) => b.name === (last - from > 3 ? 'advance_12' : 'advance_1'));
			await until(`(now) => !now.busy && now.month > ${from}`);
			took += (Date.now() - began) / 1000;
		}
		console.log(`${'year'.padEnd(28)} ${took.toFixed(2).padStart(6)} s`);
		if (took > BUDGET.year) slow.push(`year: ${took.toFixed(1)} s, over ${BUDGET.year}`);
	}
	if (slow.length > 0) throw new Error(`over budget:\n${slow.join('\n')}`);
}

main().catch((e) => {
	console.error(`web smoke test failed: ${e.message || e}`);
	process.exitCode = 1;
});
