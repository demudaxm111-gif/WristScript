// Вставь в Scriptable. Подставь свои переменные из скрипта вместо примера.
function wristScript(title, value, note, percent) {
  const fields = {title, value, note, percent}
  const query = Object.entries(fields).map(([k,v]) =>
    k + "=" + encodeURIComponent(String(v))).join("&")
  if (config.runsInApp) Safari.open("wristscript://set?" + query)
}
wristScript("Чтение", "24", "страницы из 40", 60)
