// Intro de "El tesoro de Cortez".
// Escena 1: noche tranquila en el Caribe, la cámara baja del cielo al mar, textos y título.
// Escena 2: llega la tormenta; cala oculta entre los árboles donde, con cada relámpago,
//           una roca del mar revela su forma de calavera.
// Todo se dibuja a 320x200 con código (sin imágenes externas).

(() => {
  const W = 320, H = 200;
  const lienzo = document.getElementById('escena');
  const g = lienzo.getContext('2d');
  g.imageSmoothingEnabled = false;

  const $ = (id) => document.getElementById(id);
  const mostrar = (id, si = true) => $(id).classList.toggle('visible', si);

  // ---------- utilidades ----------
  let semilla = 7;
  const azar = () => { semilla = (semilla * 16807) % 2147483647; return (semilla - 1) / 2147483646; };
  const lerp = (a, b, t) => a + (b - a) * t;
  const sujetar = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
  const suave = (t) => { t = sujetar(t); return t * t * (3 - 2 * t); };
  const hex = (h) => [parseInt(h.slice(1, 3), 16), parseInt(h.slice(3, 5), 16), parseInt(h.slice(5, 7), 16)];
  // Mezcla dos colores; con f=0 el primero, con f=1 el segundo
  const mezcla = (c1, c2, f) => {
    const a = hex(c1), b = hex(c2);
    return `rgb(${Math.round(lerp(a[0], b[0], f))},${Math.round(lerp(a[1], b[1], f))},${Math.round(lerp(a[2], b[2], f))})`;
  };
  const rect = (x, y, w, h, c) => { g.fillStyle = c; g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)); };
  const poligono = (pts, c) => {
    g.fillStyle = c; g.beginPath();
    pts.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y)));
    g.closePath(); g.fill();
  };
  const elipse = (x, y, rx, ry, c) => { g.fillStyle = c; g.beginPath(); g.ellipse(x, y, rx, ry, 0, 0, Math.PI * 2); g.fill(); };

  // ---------- ESCENA 1: noche en calma ----------
  const MUNDO_ALTO = 400;          // la cámara recorre de y=0 a y=200
  const HORIZONTE = 330;
  const estrellas = Array.from({ length: 170 }, () => ({
    x: azar() * W, y: azar() * (HORIZONTE - 20), fase: azar() * 6.28, br: azar(),
  }));
  const LUNA = { x: 236, y: 252 };

  // Bandas de color del cielo (en escalones, como las paletas de 256 colores)
  const cieloNoche = ['#04030c', '#070616', '#0a0a20', '#0e102b', '#121736', '#181f42', '#1f284e', '#28335a', '#334063'];

  function dibujarIsla(baseY, color) {
    // Silueta de isla con un cerro y palmeras (origen en el horizonte)
    poligono([[18, baseY], [40, baseY - 10], [62, baseY - 26], [78, baseY - 34], [92, baseY - 30],
              [108, baseY - 18], [130, baseY - 12], [152, baseY - 4], [166, baseY]], color);
    const palmera = (x, alto, inclina) => {
      g.strokeStyle = color; g.lineWidth = 2; g.beginPath();
      g.moveTo(x, baseY - 8); g.quadraticCurveTo(x + inclina, baseY - 8 - alto / 2, x + inclina * 1.6, baseY - 8 - alto); g.stroke();
      const cx = x + inclina * 1.6, cy = baseY - 8 - alto;
      g.lineWidth = 1.5;
      [[-11, 4], [-8, -3], [9, -3], [12, 4], [0, -6]].forEach(([dx, dy]) => {
        g.beginPath(); g.moveTo(cx, cy); g.quadraticCurveTo(cx + dx / 2, cy + dy - 4, cx + dx, cy + dy + 2); g.stroke();
      });
    };
    palmera(118, 18, 3); palmera(132, 14, -2); palmera(146, 11, 4);
  }

  function dibujarBarco(x, y, color) {
    // Galeón en silueta, original y sencillo
    poligono([[x - 22, y - 4], [x + 22, y - 4], [x + 16, y + 2], [x - 18, y + 2]], color);
    poligono([[x - 24, y - 7], [x - 16, y - 7], [x - 16, y - 3], [x - 24, y - 3]], color);
    rect(x - 1, y - 32, 1, 28, color); rect(x - 11, y - 26, 1, 22, color); rect(x + 10, y - 24, 1, 20, color);
    poligono([[x - 7, y - 30], [x + 6, y - 30], [x + 7, y - 18], [x - 8, y - 18]], color);
    poligono([[x - 6, y - 16], [x + 6, y - 16], [x + 7, y - 7], [x - 7, y - 7]], color);
    poligono([[x - 16, y - 24], [x - 6, y - 24], [x - 6, y - 10], [x - 16, y - 10]], color);
    poligono([[x + 5, y - 22], [x + 15, y - 22], [x + 15, y - 9], [x + 5, y - 9]], color);
    poligono([[x + 22, y - 6], [x + 34, y - 14], [x + 22, y - 14]], color);
    rect(x - 1, y - 36, 5, 2, color); // banderín
  }

  function escena1(t, tormenta) {
    const camY = lerp(0, 200, suave(t / 11));
    g.save(); g.translate(0, -Math.round(camY));

    // cielo
    const banda = HORIZONTE / cieloNoche.length;
    cieloNoche.forEach((c, i) => rect(0, i * banda, W, banda + 1, c));

    // estrellas titilando
    estrellas.forEach((e) => {
      const b = 0.5 + 0.5 * Math.sin(t * (1 + e.br * 2) + e.fase);
      if (b * (1 - tormenta) < 0.25) return;
      g.fillStyle = `rgba(255,248,220,${(0.35 + 0.65 * b * e.br) * (1 - tormenta)})`;
      g.fillRect(Math.round(e.x), Math.round(e.y), 1, 1);
    });

    // luna con halo
    for (let r = 34; r > 14; r -= 5) elipse(LUNA.x, LUNA.y, r, r, `rgba(210,220,255,${0.025 * (1 - tormenta)})`);
    elipse(LUNA.x, LUNA.y, 13, 13, mezcla('#f3eccc', '#5a6070', tormenta));
    elipse(LUNA.x - 4, LUNA.y - 3, 3, 2, mezcla('#d9d0ac', '#4c5262', tormenta));
    elipse(LUNA.x + 4, LUNA.y + 4, 2, 2, mezcla('#ddd4b2', '#4c5262', tormenta));

    // nubes que pasan despacio
    for (let i = 0; i < 5; i++) {
      const nx = ((i * 97 + t * (3 + i)) % (W + 120)) - 60;
      const ny = 200 + i * 22;
      const c = `rgba(30,36,64,${0.55 + 0.4 * tormenta})`;
      elipse(nx, ny, 34, 5, c); elipse(nx + 18, ny - 3, 20, 5, c);
    }

    // mar
    const mar = ['#0a1430', '#0c1838', '#0f1d42', '#12234c'];
    mar.forEach((c, i) => rect(0, HORIZONTE + i * 18, W, 18, mezcla(c, '#05080e', tormenta * 0.6)));
    for (let y = HORIZONTE + 3; y < MUNDO_ALTO; y += 4) {
      const off = Math.sin(t * 0.8 + y * 0.3) * 20;
      for (let x = -20; x < W; x += 34) rect(x + off + (y % 8) * 3, y, 12, 1, 'rgba(70,90,150,0.35)');
    }
    // reflejo de la luna
    for (let y = HORIZONTE + 2; y < MUNDO_ALTO; y += 2) {
      const ancho = 3 + (y - HORIZONTE) * 0.18 + Math.sin(t * 3 + y) * 3;
      const dx = Math.sin(t * 2 + y * 0.5) * 4;
      if (Math.sin(t * 5 + y * 1.7) > -0.3)
        rect(LUNA.x - ancho / 2 + dx, y, ancho, 1, `rgba(245,236,200,${(0.55 - (y - HORIZONTE) * 0.004) * (1 - tormenta)})`);
    }

    dibujarIsla(HORIZONTE + 1, '#03040a');
    // fogata en la isla
    const fuego = 0.6 + 0.4 * Math.sin(t * 13) * Math.sin(t * 7.3);
    rect(96, HORIZONTE - 3, 2, 2, `rgba(255,${150 + 60 * fuego},60,${fuego})`);

    dibujarBarco(lerp(360, -60, t / 70), HORIZONTE + 4, '#02030a');
    g.restore();

    // oscurecimiento de la tormenta
    if (tormenta > 0) rect(0, 0, W, H, `rgba(5,8,14,${tormenta * 0.75})`);
  }

  // ---------- ESCENA 2: la cala de la calavera ----------
  semilla = 99;
  const gotas = Array.from({ length: 140 }, () => ({ x: azar() * (W + 60), y: azar() * H, v: 260 + azar() * 160, l: 4 + azar() * 5 }));
  const grietas = Array.from({ length: 14 }, () => {
    const x = 120 + azar() * 90, y = 60 + azar() * 80;
    return [[x, y], [x + (azar() - 0.5) * 10, y + 4 + azar() * 8], [x + (azar() - 0.5) * 14, y + 10 + azar() * 10]];
  });
  const bultos = Array.from({ length: 26 }, () => {
    const a = azar() * Math.PI * 2;
    return { a, r: 3 + azar() * 7 };
  });

  // Estado del relámpago
  const rayo = { brillo: 0, inicio: -99, proximo: 0, camino: [] };

  function nuevoRayo(t) {
    rayo.inicio = t;
    rayo.proximo = t + 3.5 + Math.random() * 5;
    let x = 40 + Math.random() * 240, y = 0;
    rayo.camino = [[x, y]];
    while (y < 120) { y += 6 + Math.random() * 10; x += (Math.random() - 0.5) * 22; rayo.camino.push([x, y]); }
    rayo.rama = rayo.camino.slice(2, 5).map(([px, py], i) => [px + (i + 1) * 9 * (Math.random() > 0.5 ? 1 : -1), py + i * 8]);
    Musica.trueno(0.25 + Math.random() * 0.6, 0.7 + Math.random() * 0.3);
  }

  function brilloRayo(t) {
    // Destello doble: fuerte, cae, vuelve a parpadear y se apaga
    const d = t - rayo.inicio;
    if (d < 0 || d > 0.9) return 0;
    if (d < 0.08) return 1;
    if (d < 0.16) return 0.25;
    if (d < 0.26) return 0.85;
    return 0.85 * (1 - (d - 0.26) / 0.64);
  }

  // Colores en penumbra -> colores bajo el relámpago
  const C = {
    cielo:   [['#0a1316', '#9fb3bd'], ['#0e1a1e', '#b4c6cf'], ['#132226', '#c6d5dc'], ['#182a2e', '#d3e0e4']],
    niebla:  ['#22363a', '#e1ecee'],
    mar:     ['#0c171a', '#56707a'],
    espuma:  ['#2a3c40', '#f2f8fa'],
    roca:    ['#1b2528', '#b9c7c9'],
    rocaSom: ['#151d20', '#7d8d90'],
    hueco:   ['#161e21', '#050708'],   // casi igual a la roca en penumbra: la calavera queda disimulada
    acant:   ['#0d1416', '#43555a'],
    cabana:  ['#0b1012', '#3b4548'],
    pino:    ['#070c0d', '#1f2c2e'],
    marco:   ['#020304', '#020304'],   // el bosque del primer plano siempre es silueta
  };
  const col = (par, f) => mezcla(par[0], par[1], f);

  // Contorno irregular de la roca-calavera (precalculado para que no tiemble)
  semilla = 4242;
  const contorno = [];
  for (let i = 0; i < 48; i++) {
    const a = (i / 48) * Math.PI * 2;
    const abajo = Math.sin(a) > 0.3;               // parte inferior: mandíbula más estrecha
    const rx = abajo ? 40 : 50, ry = abajo ? 56 : 44;
    const n = 1 + (azar() - 0.5) * 0.16;
    contorno.push([Math.cos(a) * rx * n, Math.sin(a) * ry * n]);
  }
  const dientes = Array.from({ length: 7 }, (_, i) => ({ x: -21 + i * 6 + (azar() - 0.5) * 2, w: 3 + azar() * 2, h: 6 + azar() * 5 }));
  const cueva = (cx, cy, rx, ry) => Array.from({ length: 12 }, (_, i) => {
    const a = (i / 12) * Math.PI * 2, n = 1 + (azar() - 0.5) * 0.35;
    return [cx + Math.cos(a) * rx * n, cy + Math.sin(a) * ry * n];
  });
  const ojoIzq = cueva(-18, 4, 12, 9), ojoDer = cueva(19, 5, 11, 10);
  const musgo = Array.from({ length: 10 }, () => [(azar() - 0.5) * 80, -30 + azar() * 70, 3 + azar() * 6]);

  function calavera(f, t) {
    const cx = 168, cy = 98;
    const roca = col(C.roca, f), sombra = col(C.rocaSom, f), hueco = col(C.hueco, f);
    const mover = (pts) => pts.map(([x, y]) => [cx + x, cy + y]);
    poligono(mover(contorno), roca);
    // sombra del lado derecho para dar volumen
    g.save(); g.globalAlpha = 0.55;
    g.beginPath(); mover(contorno).forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.closePath(); g.clip();
    elipse(cx + 30, cy + 6, 28, 60, sombra);
    g.restore();
    // manchas de musgo que rompen la forma
    musgo.forEach(([x, y, r]) => elipse(cx + x, cy + y, r, r * 0.6, mezcla('#162022', '#93a39f', f)));
    // grietas
    g.strokeStyle = sombra; g.lineWidth = 1;
    grietas.forEach((p) => { g.beginPath(); g.moveTo(...p[0]); g.lineTo(...p[1]); g.lineTo(...p[2]); g.stroke(); });
    // cuencas de los ojos (cuevas), nariz y dientes de piedra
    poligono(mover(ojoIzq), hueco);
    poligono(mover(ojoDer), hueco);
    poligono([[cx + 1, cy + 15], [cx - 5, cy + 27], [cx + 1, cy + 25], [cx + 6, cy + 28]], hueco);
    rect(cx - 22, cy + 35, 44, 9, hueco);
    // dientes de arriba cuelgan y los de abajo suben, como estalactitas
    dientes.forEach((d, i) => (i % 2
      ? rect(cx + d.x, cy + 44 - d.h * 0.5, d.w, d.h * 0.5, roca)
      : rect(cx + d.x, cy + 35, d.w, d.h * 0.6, roca)));
    // un destello rojizo en las cuencas, solo durante el relámpago
    if (f > 0.5) {
      const a = (f - 0.5) * 1.6;
      rect(cx - 19, cy + 5, 2, 2, `rgba(255,70,40,${a})`);
      rect(cx + 18, cy + 6, 2, 2, `rgba(255,70,40,${a})`);
    }
    // pinos que crecen sobre el cráneo: lo disimulan como un islote más
    pino(cx - 22, cy - 34, 18); pino(cx - 8, cy - 40, 24); pino(cx + 14, cy - 39, 16); pino(cx + 30, cy - 30, 12);
    // rocas en la base y espuma
    [[cx - 50, 150, 14, 7], [cx + 46, 151, 16, 8], [cx - 28, 155, 12, 5], [cx + 24, 156, 14, 5]].forEach(([x, y, rx, ry]) => elipse(x, y, rx, ry, roca));
    for (let i = 0; i < 9; i++) {
      const x = cx - 62 + i * 15 + Math.sin(t * 2 + i) * 3;
      rect(x, 152 + Math.sin(t * 3 + i * 2) * 1.5, 8, 1, col(C.espuma, f));
    }
  }

  function acantilado(f, t) {
    // acantilado izquierdo con una cabaña torcida y pinos
    poligono([[0, 96], [22, 92], [48, 94], [70, 99], [88, 112], [96, 150], [0, 150]], col(C.acant, f));
    const cab = col(C.cabana, f);
    poligono([[34, 94], [74, 96], [73, 78], [35, 77]], cab);
    poligono([[28, 79], [54, 62], [82, 80]], cab);       // techo
    rect(60, 64, 4, 8, cab);                              // chimenea
    for (let i = 0; i < 6; i++) rect(36 + i * 7, 94, 1, 8, cab); // pilotes
    // ventana con luz de vela
    const vela = 0.55 + 0.45 * Math.sin(t * 9) * Math.sin(t * 4.1);
    rect(44, 82, 5, 5, `rgba(255,${170 + 50 * vela},70,${0.5 + 0.5 * vela})`);
    pino(14, 96, 34); pino(84, 106, 28); pino(26, 95, 22);
    // pinos lejanos del lado derecho
    poligono([[232, 140], [250, 116], [270, 112], [300, 118], [320, 112], [320, 150], [232, 150]], col(C.acant, f));
    pino(262, 116, 24); pino(282, 118, 30); pino(304, 114, 20);
  }

  function marcoBosque(t) {
    // primer plano: troncos y ramas enmarcan la vista, como si espiaras desde el bosque
    const c = col(C.marco, 0);
    poligono([[0, 0], [0, H], [34, H], [30, 150], [24, 110], [28, 70], [20, 30], [40, 0]], c);
    poligono([[W, 0], [W, H], [282, H], [288, 150], [296, 100], [290, 60], [302, 20], [280, 0]], c);
    // copa en arco
    g.fillStyle = c; g.beginPath(); g.moveTo(0, 0); g.lineTo(W, 0); g.lineTo(W, 30);
    g.quadraticCurveTo(W / 2, -18, 0, 36); g.closePath(); g.fill();
    // ramas que se mecen con el viento
    const viento = Math.sin(t * 1.3) * 3;
    g.strokeStyle = c; g.lineCap = 'round';
    [[24, 50, 70, 26 + viento, 3], [28, 80, 58, 70 + viento, 2], [292, 40, 240, 22 - viento, 3], [294, 70, 262, 60 - viento, 2],
     [60, 18, 96, 30 + viento, 2], [250, 14, 214, 28 - viento, 2]].forEach(([x1, y1, x2, y2, w]) => {
      g.lineWidth = w; g.beginPath(); g.moveTo(x1, y1); g.quadraticCurveTo((x1 + x2) / 2, Math.min(y1, y2) - 6, x2, y2); g.stroke();
      for (let k = 0; k < 4; k++) {
        const hx = lerp(x1, x2, 0.45 + k * 0.17), hy = lerp(y1, y2, 0.45 + k * 0.17);
        poligono([[hx - 6, hy], [hx - 3, hy - 4], [hx, hy - 1], [hx + 2, hy - 5], [hx + 6, hy], [hx + 3, hy + 5], [hx, hy + 2], [hx - 3, hy + 6]], c);
      }
    });
    // suelo y matorrales
    poligono([[0, 172], [60, 166], [120, 176], [200, 170], [260, 166], [W, 174], [W, H], [0, H]], c);
    for (let i = 0; i < 12; i++) elipse(i * 29 + 6, 172 + (i % 3) * 3, 14, 7, c);
  }

  let fActual = 0;
  function pino(x, y, h) {
    const c = col(C.pino, fActual);
    for (let k = 0; k < 4; k++) poligono([[x, y - h + k * h / 5], [x - 3 - k * h / 14, y - h / 2 + k * h / 6], [x + 3 + k * h / 14, y - h / 2 + k * h / 6]], c);
    rect(x - 1, y - h / 3, 2, h / 3, c);
  }

  function escena2(t) {
    if (t >= rayo.proximo) nuevoRayo(t);
    const f = brilloRayo(t);
    fActual = f;

    // cielo tormentoso
    C.cielo.forEach((par, i) => rect(0, i * 30, W, 31, col(par, f)));
    // nubes de tormenta en movimiento
    for (let i = 0; i < 8; i++) {
      const x = ((i * 61 + t * (5 + i % 3)) % (W + 100)) - 50;
      const y = 22 + (i % 4) * 12;
      const c = mezcla('#0b1518', '#8fa4ad', f * 0.8);
      elipse(x, y, 40, 9, c); elipse(x + 20, y - 5, 24, 8, c);
    }
    // el rayo
    if (f > 0.2 && rayo.camino.length) {
      g.strokeStyle = `rgba(255,255,255,${f})`; g.lineWidth = 2; g.beginPath();
      rayo.camino.forEach(([x, y], i) => (i ? g.lineTo(x, y) : g.moveTo(x, y))); g.stroke();
      g.lineWidth = 1; g.beginPath(); g.moveTo(...rayo.camino[2]);
      rayo.rama.forEach(([x, y]) => g.lineTo(x, y)); g.stroke();
    }
    // mar
    rect(0, 120, W, 80, col(C.mar, f));
    for (let y = 124; y < 175; y += 5) {
      const off = Math.sin(t * 1.2 + y) * 10;
      for (let x = -20; x < W; x += 28) rect(x + off, y, 10, 1, mezcla('#1a2a2e', '#a7bec6', f));
    }
    // niebla baja
    for (let i = 0; i < 5; i++) {
      const x = ((i * 83 + t * 6) % (W + 160)) - 80;
      g.save(); g.globalAlpha = 0.18 + 0.1 * f;
      elipse(x, 132 + (i % 2) * 6, 70, 7, col(C.niebla, f));
      g.restore();
    }

    acantilado(f, t);
    calavera(f, t);

    // lluvia
    g.strokeStyle = mezcla('#3c5258', '#e8f2f5', f); g.lineWidth = 1; g.beginPath();
    gotas.forEach((d) => {
      const y = (d.y + t * d.v) % H;
      const x = ((d.x - t * d.v * 0.3) % (W + 60) + W + 60) % (W + 60) - 30;
      g.moveTo(x, y); g.lineTo(x - d.l * 0.3, y + d.l);
    });
    g.stroke();

    marcoBosque(t);
  }

  // ---------- línea de tiempo ----------
  // (segundos desde que empieza la intro)
  const T = {
    texto1: [3, 8], texto2: [9, 14.5], titulo: [15.5, 23.5],
    tormenta: [21, 26],        // la noche se oscurece
    cambio: 26,                // corte a la cala de la calavera
    continuar: 32,
  };

  let t0 = null, saltado = false, fin = false, fundidoFin = 0;

  function cuadro(ahora) {
    if (t0 === null) t0 = ahora;
    let t = (ahora - t0) / 1000;
    if (saltado && t < T.cambio) { t0 = ahora - T.cambio * 1000; t = T.cambio; }

    const entre = ([a, b]) => t >= a && t < b;
    mostrar('texto1', entre(T.texto1));
    mostrar('texto2', entre(T.texto2));
    mostrar('titulo', entre(T.titulo));
    mostrar('titulo2', t >= T.cambio + 3 && !fin);
    mostrar('continuar', t >= T.continuar && !fin);

    if (t < T.cambio) {
      const tormenta = suave((t - T.tormenta[0]) / (T.tormenta[1] - T.tormenta[0]));
      escena1(t, tormenta);
      // primeros relámpagos lejanos mientras el cielo se cierra
      if (t > 23.4 && t < 23.6) rect(0, 0, W, H, 'rgba(220,230,255,0.5)');
      if (t > 24.6 && t < 24.7) rect(0, 0, W, H, 'rgba(220,230,255,0.7)');
    } else {
      if (rayo.proximo === 0) { rayo.proximo = T.cambio + 1.2; Musica.trueno(0.1, 0.5); }
      escena2(t);
    }

    // fundido desde negro al inicio, y fundido rápido en el corte de escena
    const negro = Math.max(1 - t / 3, t >= T.cambio ? 1 - (t - T.cambio) / 1.2 : 0, fundidoFin);
    if (negro > 0) rect(0, 0, W, H, `rgba(0,0,0,${sujetar(negro)})`);

    if (fin) fundidoFin = Math.min(1, fundidoFin + 0.02);
    if (fin && fundidoFin >= 1) {
      // Aquí termina la intro: el juego puede escuchar este evento para empezar.
      window.dispatchEvent(new CustomEvent('intro:fin'));
      return;
    }
    requestAnimationFrame(cuadro);
  }

  function avanzar() {
    if (t0 === null) return;
    const t = (performance.now() - t0) / 1000;
    if (t < T.cambio) saltado = true;           // salta a la escena de la tormenta
    else if (t >= T.continuar - 2 && !fin) { fin = true; Musica.desvanecer(2); }
  }

  $('inicio').addEventListener('click', (e) => {
    e.stopPropagation();
    $('inicio').classList.add('oculto');
    Musica.iniciar();
    requestAnimationFrame(cuadro);
    setTimeout(() => {
      document.addEventListener('click', avanzar);
      document.addEventListener('keydown', avanzar);
    }, 300);
  });

  // Provisional: mientras no exista la primera escena jugable, se muestra un aviso.
  window.addEventListener('intro:fin', () => {
    g.fillStyle = '#000'; g.fillRect(0, 0, W, H);
    g.fillStyle = '#d8c48a'; g.font = '10px Georgia'; g.textAlign = 'center';
    g.fillText('Continuará...', W / 2, H / 2);
  });

  // Para revisar la intro desde un minuto concreto: index.html?t=26
  const desde = parseFloat(new URLSearchParams(location.search).get('t'));
  if (!isNaN(desde)) {
    $('inicio').classList.add('oculto');
    t0 = performance.now() - desde * 1000;
    requestAnimationFrame(cuadro);
    document.addEventListener('click', avanzar);
    document.addEventListener('keydown', avanzar);
  }
})();
