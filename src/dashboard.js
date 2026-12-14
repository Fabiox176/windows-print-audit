'use strict';
const el = id => document.getElementById(id);
const data = JSON.parse(el('dataset').textContent);
const format = value => value === null ? '—' : value.toLocaleString('es-AR');
const text = (id, value) => { el(id).textContent = value; };
function add(parent, tag, content = '') {
  const item = document.createElement(tag);
  item.textContent = content;
  parent.append(item);
  return item;
}

const size = 8;
let page = 0;
let selection = [];
let metric = 'pages';
const dates = [...new Set(data.map(job => job.DiaUTC))].sort();
const queues = [...new Set(data.map(job => job.Cola))].sort();
for (const queue of queues) el('queue').add(new Option(queue, queue));
for (const id of ['from', 'to']) {
  el(id).min = dates[0] || '';
  el(id).max = dates.at(-1) || '';
  el(id).disabled = !dates.length;
}

function groupBy(key) {
  const groups = new Map();
  for (const row of selection) {
    const name = row[key];
    if (!groups.has(name)) groups.set(name, { name, jobs: 0, pages: null });
    const group = groups.get(name);
    group.jobs++;
    if (row.Paginas !== null) group.pages = (group.pages ?? 0) + row.Paginas;
  }
  return groups;
}

function drawCharts() {
  const days = groupBy('DiaUTC');
  const ranking = [...groupBy('Cola').values()];
  const pages = metric === 'pages';
  const label = pages ? 'Páginas' : 'Trabajos';
  el('byPages').setAttribute('aria-pressed', String(pages));
  el('byJobs').setAttribute('aria-pressed', String(!pages));
  text('metric', label);
  const daily = el('daily');
  const list = el('ranking');
  daily.replaceChildren();
  list.replaceChildren();
  if (!selection.length) {
    text('daily', 'Sin trabajos para mostrar.');
    text('ranking', 'Sin colas para mostrar.');
    return;
  }
  const maxDay = Math.max(1, ...[...days.values()].map(d => d[metric]));
  const start = el('from').value > dates[0] ? el('from').value : dates[0];
  const end = el('to').value && el('to').value < dates.at(-1) ? el('to').value : dates.at(-1);
  for (let day = Date.parse(start); day <= Date.parse(end); day += 86400000) {
    const iso = new Date(day).toISOString().slice(0, 10);
    const group = days.get(iso);
    const value = group ? group[metric] : 0;
    const col = add(daily, 'div');
    col.className = 'day';
    col.title = iso + ' · ' + label + ': ' + format(value) + ' · Trabajos: ' + (group?.jobs || 0);
    col.setAttribute('aria-label', col.title);
    add(col, 'b', format(value));
    add(col, 'i').style.height = (value / maxDay * 125) + 'px';
    add(col, 'span', iso.slice(5).split('-').reverse().join('/'));
  }
  ranking.sort((a, b) => (b[metric] ?? 0) - (a[metric] ?? 0) || a.name.localeCompare(b.name));
  const maxQueue = ranking[0][metric] || 1;
  for (const group of ranking) {
    const row = add(list, 'div');
    row.className = 'rank';
    add(row, 'span', group.name);
    add(add(row, 'div'), 'i').style.width = (100 * group[metric] / maxQueue) + '%';
    add(row, 'b', format(group[metric]));
  }
}

function drawTable(printAll = false) {
  const rows = el('rows');
  const start = printAll ? 0 : page * size;
  const end = printAll ? selection.length : Math.min(start + size, selection.length);
  rows.replaceChildren();
  for (const job of selection.slice(start, end)) {
    const row = add(rows, 'tr');
    add(row, 'td', job.DiaUTC.split('-').reverse().join('/'));
    add(row, 'td', job.Cola);
    add(row, 'td', format(job.Paginas));
    const status = add(add(row, 'td'), 'span', job.Estado);
    if (job.Paginas === null) status.className = 'unknown';
  }
  const count = selection.length;
  text('total', count === 1 ? '1 trabajo' : format(count) + ' trabajos');
  text('range', count ? (start + 1) + '–' + end + ' de ' + format(count) : 'Sin resultados');
  el('prev').disabled = start === 0;
  el('next').disabled = end >= count;
}

function refresh() {
  const start = el('from').value;
  const end = el('to').value;
  const queue = el('queue').value;
  const status = el('status').value;
  const invalid = start && end && start > end;
  selection = invalid ? [] : data.filter(job =>
    (!start || job.DiaUTC >= start) && (!end || job.DiaUTC <= end) &&
    (!queue || job.Cola === queue) && (!status || job.Estado === status)
  );
  page = 0;
  const count = selection.length;
  const known = selection.filter(job => job.Paginas !== null);
  const total = known.reduce((sum, job) => sum + job.Paginas, 0);
  text('jobs', format(count));
  text('pages', known.length ? format(total) : '—');
  text('scope', 'De ' + format(data.length) + ' en el informe');
  text('known', known.length === 1 ? '1 trabajo con dato' : format(known.length) + ' trabajos con dato');
  text('missing', format(count - known.length));
  text('ratio', count ? ((count - known.length) / count).toLocaleString('es-AR',
    {style: 'percent', maximumFractionDigits: 1}) + ' de la selección' : 'Sin trabajos');
  text('queues', format(new Set(selection.map(job => job.Cola)).size));
  text('message', invalid ? 'La fecha inicial no puede ser posterior a la final.' :
    !data.length ? 'No hay trabajos válidos en este informe.' :
    !count ? 'No hay trabajos para los filtros elegidos. Probá otra combinación.' : '');
  el('export').disabled = el('print').disabled = !count;
  drawCharts();
  drawTable();
}

function reset() {
  el('from').value = dates[0] || '';
  el('to').value = dates.at(-1) || '';
  el('queue').value = el('status').value = '';
  metric = 'pages';
  refresh();
}
for (const id of ['from', 'to', 'queue', 'status']) el(id).addEventListener('change', refresh);
el('byPages').onclick = () => { metric = 'pages'; drawCharts(); };
el('byJobs').onclick = () => { metric = 'jobs'; drawCharts(); };
el('prev').onclick = () => { page--; drawTable(); };
el('next').onclick = () => { page++; drawTable(); };
el('reset').onclick = reset;
el('print').onclick = () => window.print();
window.addEventListener('beforeprint', () => drawTable(true));
window.addEventListener('afterprint', () => drawTable());

el('export').onclick = () => {
  // Solo campos normalizados: día ISO, alias de cola, entero o vacío y estado.
  const lines = ['DiaUTC,Cola,Paginas,Estado'];
  for (const job of selection) lines.push([job.DiaUTC, job.Cola, job.Paginas, job.Estado].join(','));
  const blob = new Blob(['\uFEFF', lines.join('\r\n')], {type:'text/csv;charset=utf-8'});
  const link = document.createElement('a');
  link.href = URL.createObjectURL(blob);
  link.download = 'print-audit-' + (el('queue').value || 'todas') + '.csv';
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 3000);
};
reset();
