# Accessibility code patterns

## Name and role

Avoid: `<div onclick="save()">Save</div>`

Prefer: `<button type="button" onclick="save()">Save</button>`

## Form label and error

```html
<label for="email">Work email</label>
<input id="email" name="email" type="email" aria-describedby="email-error" required>
<p id="email-error" role="status" aria-live="polite"></p>
```

Associate the error with its field, explain the correction, move focus to the first invalid control when submitting, and preserve visible focus. Test with keyboard and screen reader; ARIA does not replace native HTML semantics.

## Focus

```css
:focus-visible { outline: 3px solid #b54708; outline-offset: 3px; }
```

## Data table

```html
<table><caption>Employee attendance by date</caption>
<thead><tr><th scope="col">Employee</th><th scope="col">Present days</th></tr></thead>
<tbody><tr><th scope="row">Morgan Lee</th><td>20</td></tr></tbody></table>
```

Check color contrast with a contrast analyzer; do not rely on color alone to convey state. These examples are instructional and do not constitute a complete WCAG audit.
