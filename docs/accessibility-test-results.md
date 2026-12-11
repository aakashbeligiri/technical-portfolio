# Accessibility and browser test results

**Run date:** 2026-12-11 UTC
**Target:** local portfolio at `http://127.0.0.1:8000/`
**Browser:** Chromium via Playwright 1.66.0
**Automated checker:** axe-core 4.14.1

## axe-core results

The audit enabled axe tags `wcag2a`, `wcag2aa`, `wcag21a`, and `wcag21aa` at both 1280 × 900 and 375 × 812. It recorded zero violations at both viewports (28 rules passed on desktop and 29 on mobile; zero incomplete checks in each result). The machine-readable output is `tests/accessibility/results.json`.

## Browser checks

The automated smoke test confirmed that the skip link receives focus after Tab, employee search and department filter update results, the browser ETL simulation reports its sample outcome, invalid form submission moves focus to the first invalid field, sets `aria-invalid`, and announces an error, the code-copy button reports success, the page reflows at the mobile viewport, six representative downloadable paths return HTTP 200, all 29 same-origin links return successful responses, and no browser console errors or failed network responses were observed.

The test harness invokes most controls programmatically; it is not a full manual keyboard walkthrough. It does not use a screen reader, inspect every page state or browser, evaluate zoom beyond the mobile viewport, validate color combinations independently, or assess server-side behavior. An automated pass does not establish WCAG conformance. Manual keyboard, JAWS/NVDA, zoom, and assistive-technology review remain appropriate before making a conformance claim.

These results describe a local build of this static portfolio only. They are not evidence that the independent sample SQL, RDL reports, SSIS workflow, or .NET API has been run in its target runtime.
