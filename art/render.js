// Renders the SVG sources in this directory to the PNGs shipped in rootfs/.
// usage: node render.js   (needs playwright)
const { chromium } = require('playwright');
const path = require('path');
const jobs = [
  ['wallpaper-horizon.svg', 2560, 1440, '../rootfs/usr/share/backgrounds/crunchyboy/horizon.png', false],
  ['wallpaper-circuit.svg', 2560, 1440, '../rootfs/usr/share/backgrounds/crunchyboy/circuit.png', false],
  ['grub.svg', 1920, 1080, '../rootfs/boot/grub/crunchyboy.png', false],
  ['logo.svg', 256, 256, '../rootfs/usr/share/plymouth/themes/crunchyboy/logo.png', true],
];
(async () => {
  const b = await chromium.launch();
  for (const [src, w, h, out, transparent] of jobs) {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    await p.goto('file://' + path.resolve(__dirname, src));
    await p.evaluate(([w, h]) => { const s = document.documentElement; s.setAttribute('width', w); s.setAttribute('height', h); }, [w, h]);
    await p.screenshot({ path: path.resolve(__dirname, out), omitBackground: transparent });
    await p.close();
  }
  await b.close();
})();
