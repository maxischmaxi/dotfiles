"use strict";

(() => {
  const COLS = 24;
  const ROWS = 16;
  const CELL = 20;
  const FOOD_COLOR = "#e5484d";
  const BEST_KEY = "snake-best";

  const toggleEl = document.getElementById("snake-toggle");
  const rootEl = document.getElementById("snake");
  const canvas = document.getElementById("snake-canvas");
  const scoreEl = document.getElementById("snake-score");
  const bestEl = document.getElementById("snake-best");
  const msgEl = document.getElementById("snake-msg");
  const ctx = canvas.getContext("2d");

  const KEYS = {
    arrowup: { x: 0, y: -1 },
    w: { x: 0, y: -1 },
    k: { x: 0, y: -1 },
    arrowdown: { x: 0, y: 1 },
    s: { x: 0, y: 1 },
    j: { x: 0, y: 1 },
    arrowleft: { x: -1, y: 0 },
    a: { x: -1, y: 0 },
    h: { x: -1, y: 0 },
    arrowright: { x: 1, y: 0 },
    d: { x: 1, y: 0 },
    l: { x: 1, y: 0 },
  };

  let snake, dir, queue, food, score, over, paused;
  let best = Number(localStorage.getItem(BEST_KEY)) || 0;
  let timer = null;

  function setupCanvas() {
    const dpr = window.devicePixelRatio || 1;
    canvas.width = COLS * CELL * dpr;
    canvas.height = ROWS * CELL * dpr;
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
  }

  function placeFood() {
    const free = [];
    for (let y = 0; y < ROWS; y++) {
      for (let x = 0; x < COLS; x++) {
        if (!snake.some((p) => p.x === x && p.y === y)) free.push({ x, y });
      }
    }
    food = free.length ? free[Math.floor(Math.random() * free.length)] : null;
  }

  function reset() {
    const y = Math.floor(ROWS / 2);
    const x = Math.floor(COLS / 2);
    snake = [
      { x, y },
      { x: x - 1, y },
      { x: x - 2, y },
    ];
    dir = { x: 1, y: 0 };
    queue = [];
    score = 0;
    over = false;
    paused = false;
    placeFood();
    updateHud();
  }

  function updateHud() {
    scoreEl.textContent = String(score);
    bestEl.textContent = "best " + best;
    let msg = "";
    if (over) msg = (food ? "game over" : "gewonnen") + " · enter für neustart";
    else if (paused) msg = "pause";
    msgEl.textContent = msg;
    msgEl.hidden = !msg;
  }

  function endGame() {
    over = true;
    if (score > best) {
      best = score;
      localStorage.setItem(BEST_KEY, String(best));
    }
  }

  function step() {
    if (queue.length) dir = queue.shift();
    const head = { x: snake[0].x + dir.x, y: snake[0].y + dir.y };
    const ate = food && head.x === food.x && head.y === food.y;
    // the tail cell is free again this tick unless we grow
    const body = ate ? snake : snake.slice(0, -1);
    const hitWall = head.x < 0 || head.y < 0 || head.x >= COLS || head.y >= ROWS;
    if (hitWall || body.some((p) => p.x === head.x && p.y === head.y)) {
      endGame();
      return;
    }
    snake.unshift(head);
    if (ate) {
      score++;
      placeFood();
      if (!food) endGame();
    } else {
      snake.pop();
    }
  }

  function draw() {
    ctx.clearRect(0, 0, COLS * CELL, ROWS * CELL);
    if (food) {
      ctx.fillStyle = FOOD_COLOR;
      ctx.beginPath();
      ctx.arc((food.x + 0.5) * CELL, (food.y + 0.5) * CELL, CELL * 0.35, 0, Math.PI * 2);
      ctx.fill();
    }
    // resolved per frame so a light/dark switch is picked up
    ctx.fillStyle = getComputedStyle(canvas).color;
    snake.forEach((p, i) => {
      ctx.globalAlpha = i === 0 ? 1 : 0.75;
      ctx.fillRect(p.x * CELL + 1, p.y * CELL + 1, CELL - 2, CELL - 2);
    });
    ctx.globalAlpha = 1;
  }

  function stopLoop() {
    clearTimeout(timer);
    timer = null;
  }

  function tick() {
    step();
    draw();
    updateHud();
    if (over) stopLoop();
    else timer = setTimeout(tick, Math.max(60, 130 - score * 2));
  }

  function startLoop() {
    stopLoop();
    timer = setTimeout(tick, 130);
  }

  function restart() {
    reset();
    draw();
    startLoop();
  }

  function setPaused(value) {
    if (over || paused === value) return;
    paused = value;
    if (paused) stopLoop();
    else startLoop();
    updateHud();
  }

  function open() {
    rootEl.hidden = false;
    toggleEl.blur();
    setupCanvas();
    restart();
  }

  function close() {
    stopLoop();
    rootEl.hidden = true;
  }

  toggleEl.addEventListener("click", () => {
    if (rootEl.hidden) open();
    else close();
  });

  document.addEventListener("keydown", (e) => {
    if (rootEl.hidden || e.ctrlKey || e.metaKey || e.altKey) return;
    const key = e.key.toLowerCase();

    if (key === "escape") {
      close();
    } else if (key === "enter") {
      if (over) restart();
    } else if (key === " ") {
      if (over) restart();
      else setPaused(!paused);
    } else if (KEYS[key]) {
      if (over || paused) return e.preventDefault();
      const next = KEYS[key];
      const last = queue.length ? queue[queue.length - 1] : dir;
      const sameAxis = next.x === last.x || next.x === -last.x;
      if (!sameAxis && queue.length < 2) queue.push(next);
    } else {
      return;
    }
    e.preventDefault();
  });

  window.addEventListener("blur", () => {
    if (!rootEl.hidden) setPaused(true);
  });
})();
