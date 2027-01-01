// All DOM updates: score box, chips, callouts and the overlay screens.
const $ = (id) => document.getElementById(id);

export function renderHud({ state, stage, stageIndex, stageCount, gold, owned, upgrades, hint }) {
  $('stage').textContent = `${stageIndex + 1}/${stageCount} ${stage.name}`;
  $('score').textContent = state.score;
  $('darts').textContent = `${state.dartsLeft} darts · ${state.doubleOut ? 'double out' : 'straight out'}`;
  $('gold').textContent = `${gold} gold`;

  $('visit').replaceChildren(...[0, 1, 2].map((i) => {
    const dart = state.visit[i];
    const el = document.createElement('span');
    el.className = 'tavern-chip';
    el.dataset.active = Boolean(dart);
    el.textContent = !dart ? '–'
      : dart.points !== dart.hit.value ? `${dart.hit.label} +${dart.points}`
      : dart.hit.label;
    return el;
  }));

  $('perks').replaceChildren(...upgrades.filter((u) => owned[u.id]).map((u) => {
    const el = document.createElement('span');
    el.className = 'tavern-chip';
    el.dataset.active = 'true';
    el.title = u.text;
    el.textContent = owned[u.id] > 1 ? `${u.name} x${owned[u.id]}` : u.name;
    return el;
  }));

  $('hint').textContent = hint ? `Finish: ${hint.map((b) => b.label).join(' ')}` : 'Hold to aim, release to throw';
}

export function callout(text, kind = '') {
  const el = document.createElement('div');
  el.className = `tavern-callout ${kind ? `tavern-callout--${kind}` : ''}`;
  el.textContent = text;
  $('callouts').append(el);
  setTimeout(() => el.remove(), 1400);
}

export const closeOverlay = () => { $('overlay').hidden = true; };

const button = (className, html, onClick) => {
  const el = document.createElement('button');
  el.type = 'button';
  el.className = className;
  el.innerHTML = html; // only ever built from our own constants
  el.addEventListener('click', onClick);
  return el;
};

// A simple screen: title, paragraphs, one primary button.
export function showScreen({ title, lines, action, onAction }) {
  const panel = document.createElement('div');
  panel.className = 'panel tavern-stage tavern-felt--parchment';
  panel.innerHTML = `<h1>${title}</h1>${lines.map((l) => `<p>${l}</p>`).join('')}<div class="row"></div>`;
  panel.querySelector('.row').append(
    button('tavern-btn tavern-btn--primary', `${action} <span class="tavern-keycap">Space</span>`, onAction));
  $('overlay').replaceChildren(panel);
  $('overlay').hidden = false;
}

export function showShop({ gold, offers, sold, owned, rerollCost, nextStage, onBuy, onReroll, onNext }) {
  const panel = document.createElement('div');
  panel.className = 'panel tavern-stage tavern-felt--green';
  panel.innerHTML = `<h1>The Back Room</h1><p>You have <b>${gold} gold</b>. Next up: ${nextStage}</p>
    <div class="row"></div><div class="row"></div>`;
  const [cards, actions] = panel.querySelectorAll('.row');

  offers.forEach((u, i) => {
    const bought = sold.has(u.id);
    const card = button(`tavern-card ${u.kind === 'Score' ? 'tavern-card--red' : ''} ${bought ? 'tavern-card--back' : ''}`,
      bought ? '<b>Sold</b>'
        : `<span>${u.kind} <span class="tavern-keycap">${i + 1}</span></span><b>${u.name}</b>
           <span>${u.text}</span><span>Owned ${owned[u.id] || 0}/${u.max}</span><span class="price">${u.cost} gold</span>`,
      () => onBuy(i));
    card.disabled = !bought && gold < u.cost;
    cards.append(card);
  });

  const reroll = button('tavern-btn', `Reroll ${rerollCost}g <span class="tavern-keycap">R</span>`, onReroll);
  reroll.disabled = gold < rerollCost;
  actions.append(reroll,
    button('tavern-btn tavern-btn--primary', 'Next tavern <span class="tavern-keycap">Space</span>', onNext));
  $('overlay').replaceChildren(panel);
  $('overlay').hidden = false;
}
