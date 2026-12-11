# Accessibility examples

These examples support WCAG 2.1 AA techniques used in government application work. They are focused patterns, not a complete accessibility audit.

## 1. Labels and relationships — WCAG 1.3.1, 3.3.2

Before: `<input placeholder="Work email">`

After:

```html
<label for="email">Work email</label>
<input id="email" name="email" type="email" autocomplete="email" required>
```

## 2. Keyboard operability and name/role — WCAG 2.1.1, 4.1.2

Before: `<div onclick="save()">Save</div>`

After: `<button type="button" onclick="save()">Save</button>`

Native controls provide keyboard behavior, focus, and an accessible name without recreating those behaviors with ARIA.

## 3. Visible focus — WCAG 2.4.7, 2.4.3

```css
:focus-visible { outline: 3px solid #b54708; outline-offset: 3px; }
```

Keep the focus indicator visible against the surrounding surface and maintain a logical tab order.

## 4. Validation and announcements — WCAG 3.3.1, 3.3.2, 4.1.3

```html
<label for="email">Work email</label>
<input id="email" type="email" aria-invalid="true" aria-describedby="email-error" required>
<p id="email-error">Enter a valid work email address.</p>
<p role="status" aria-live="polite">Please correct the highlighted field.</p>
```

On submit, associate errors with their controls, move focus to the first invalid field, and announce the outcome. Avoid announcing every keystroke.

## 5. Contrast and status — WCAG 1.4.3

Do not use light gray body text on white for essential information. For example, use dark text such as `#1b2733` on white and check each foreground/background pair with a contrast analyzer. Convey status in text or with an icon as well as color.

## 6. Semantic data table — WCAG 1.3.1

```html
<table>
  <caption>Employee attendance by date</caption>
  <thead><tr><th scope="col">Employee</th><th scope="col">Present days</th></tr></thead>
  <tbody><tr><th scope="row">Morgan Lee</th><td>20</td></tr></tbody>
</table>
```

## 7. Reflow and bypass blocks — WCAG 1.4.10, 2.4.1

Provide a skip link to the main content, allow content to reflow without two-dimensional scrolling at narrow viewports, and keep controls operable at zoom. Automated checks do not replace keyboard and screen-reader review.
