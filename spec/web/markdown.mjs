// The static English article vocabulary. Keep fragment links aimed at the
// original HTML, where their targets exist, even when read off site.
export const compact = text => text.replace(/\s+/g, ' ').trim();

export function markdown(main, url) {
  const article = main.cloneNode(true);
  article.querySelectorAll([
    'script', 'style', 'template', 'svg', 'canvas', 'nav', '[hidden]', '[aria-hidden=true]',
    'form', 'fieldset', 'button', 'select', 'label', 'textarea', 'output', '.actions', '#join',
    '.dots:has(textarea)', '.dots:has(svg)',
  ].join(',')).forEach(el => el.remove());

  const example = article.querySelector('#example');
  if (example) {
    const link = main.ownerDocument.createElement('a');
    link.href = '#example';
    link.textContent = example.querySelector('.note').textContent;
    const paragraph = main.ownerDocument.createElement('p');
    paragraph.append(link);
    example.replaceChildren(paragraph);
  }
  const children = el => [...el.childNodes].map(render).join('');
  const inline = el => compact(children(el));
  const block = text => text ? '\n\n' + text + '\n\n' : '';
  function table(el) {
    const rows = [...el.querySelectorAll('tr')].map(row =>
      [...row.children].map(cell => inline(cell).replaceAll('|', '\\|')));
    const caption = el.querySelector('caption');
    rows.splice(1, 0, rows[0].map(() => '---'));
    return (caption ? block(inline(caption)) : '') + block(rows.map(row => '| ' + row.join(' | ') + ' |').join('\n'));
  }
  function render(el) {
    if (el.nodeType === 3) return el.data.replace(/\s+/g, ' ');
    if (el.nodeType !== 1) return '';
    switch (el.localName) {
      case 'h1': case 'h2': case 'h3': case 'h4':
        return block('#'.repeat(Number(el.localName[1])) + ' ' + inline(el));
      case 'summary': return block('### ' + inline(el));
      case 'p': return block(inline(el));
      case 'br': return ' ';
      case 'pre': return block('```\n' + el.textContent.trim() + '\n```');
      case 'code': return '`' + el.textContent + '`';
      case 'small': return ' (' + inline(el) + ')';
      case 'sup': return '^' + inline(el);
      case 'sub': return '_' + inline(el);
      case 'strong': return '**' + inline(el) + '**';
      case 'em': return '*' + inline(el) + '*';
      case 'a': {
        const href = new URL(el.getAttribute('href'), url);
        if (href.protocol !== 'https:') throw Error('Unexpected link ' + href);
        return '[' + inline(el) + '](' + href.href.replaceAll('(', '%28').replaceAll(')', '%29') + ')';
      }
      case 'table': return table(el);
      case 'ul': case 'ol': return block([...el.children].map((li, i) =>
        (el.localName === 'ul' ? '- ' : (i + 1) + '. ') + inline(li)).join('\n'));
      case 'dt': return '\n- **' + inline(el) + '** ';
      case 'dd': return inline(el) + '\n';
      case 'dl': return block(children(el).trim());
      default: return children(el);
    }
  }
  const body = render(article).replace(/[ \t]+$/gm, '').replace(/\n{3,}/g, '\n\n').trim();
  return body + '\n\n[English source](' + url + ') · [Web Profile 0.1 draft](https://halaqa.io/halaqa.json)\n';
}
