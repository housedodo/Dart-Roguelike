// Gold orders: small numbers that are worth nothing on the scoreboard but pay
// in gold. Three are chalked up each game and each pays once. `step` gets the
// progress so far and returns the new progress; `goal` completes the order.
const small = (h) => h.number >= 1 && h.number <= 6;

export const ORDERS = [
  { id: 'count', name: 'One Two Three', text: '1, then 2, then 3', gold: 16, goal: 3,
    step: (p, h) => (h.number === p + 1 ? p + 1 : p) },
  { id: 'breakfast', name: 'Bed and Breakfast', text: '20, 5 and 1 in one turn', gold: 8, goal: 3,
    step: (_, h, turn) => new Set(turn.map((d) => d.number).filter((n) => [20, 5, 1].includes(n))).size },
  { id: 'sevens', name: 'Lucky Sevens', text: 'Hit 7 three times', gold: 12, goal: 3,
    step: (p, h) => p + (h.number === 7 ? 1 : 0) },
  { id: 'change', name: 'Small Change', text: 'Three different of 1-6 in one turn', gold: 12, goal: 3,
    step: (_, h, turn) => new Set(turn.filter(small).map((d) => d.number)).size },
  { id: 'tiny', name: 'Tiny Double', text: 'Double 1, 2 or 3', gold: 10, goal: 1,
    step: (p, h) => (h.ring === 'double' && h.number <= 3 ? 1 : p) },
  { id: 'fours', name: 'Pair of Fours', text: 'Two 4s in a row', gold: 10, goal: 2,
    step: (p, h) => (h.number === 4 ? p + 1 : 0) },
  { id: 'dime', name: 'Five and Dime', text: '5, then 10', gold: 9, goal: 2,
    step: (p, h) => (p === 0 && h.number === 5 ? 1 : p === 1 && h.number === 10 ? 2 : p) },
];

export function rollOrders(rng, count = 3) {
  const pool = [...ORDERS];
  return Array.from({ length: count }, () => {
    const [order] = pool.splice(Math.floor(rng() * pool.length), 1);
    return { ...order, progress: 0, done: false };
  });
}

// Advance every open order. Returns the ones this dart completed.
export function advanceOrders(orders, hit, turn) {
  return orders.filter((o) => {
    if (o.done) return false;
    o.progress = o.step(o.progress, hit, turn);
    o.done = o.progress >= o.goal;
    return o.done;
  });
}
