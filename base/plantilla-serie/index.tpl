<!doctype html>
<!-- Plantilla de sistema: sala real siempre visible + presentador recortado como capa de oclusión. 1080×1920, 30 fps, HyperFrames 0.8.229.
     index.html es GENERADO: editar index.tpl y correr build.py. Lo que cambia por pieza está marcado con «FICHA».
     Capas (z-index): cámara 0 · #atras 3 (gráficos DETRÁS de la cabeza) · #pres 4 (recorte) · #frente 5 · lower third 6 · avance 8 · subtítulos 20 · tarjeta final 30 · grano 40.
     No trae gráficos hechos: cada pieza dibuja su propio objeto. Ejemplo terminado: ejemplo/index.tpl de la skill. -->
<html lang="es">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=1080, height=1920" />
    <script src="vendor/gsap.min.js"></script>
    <style>
      @font-face { font-family: "Anton"; src: url("fuentes/anton.ttf") format("truetype"); font-weight: 400; }
      @font-face { font-family: "Inter"; src: url("fuentes/inter.ttf") format("truetype"); font-weight: 100 900; }
      @font-face { font-family: "Plex Mono"; src: url("fuentes/plexmono-500.ttf") format("truetype"); font-weight: 500; }
      :root {
        --tinta: #0B0D10; --grafito: #171B21; --hueso: #F2EDE4; --ambar: #F5B301; --acero: #5B8DA6; --rojo: #C8322B; --niebla: #8A919C;
        /* FICHA: medidas del rostro en un cuadro de la toma (cuadro 1080×1920) */
        --ojos: 46.4%;     /* altura de los ojos: origen del punch-in */
        --cara-x: 47%;   /* centro horizontal del rostro */
        --cabeza: 636px;   /* y donde empieza la cabeza: nada de gráficos en zona alta por debajo de cabeza − 40 */
      }
      * { margin: 0; padding: 0; box-sizing: border-box; }
      html, body { width: 1080px; height: 1920px; overflow: hidden; background: var(--tinta); }
      #root { position: relative; width: 100%; height: 100%; overflow: hidden; font-family: "Inter", sans-serif; color: var(--hueso); }
      .capa { position: absolute; inset: 0; pointer-events: none; }
      .mono { font-family: "Plex Mono", monospace; font-weight: 500; letter-spacing: 0.08em; text-transform: uppercase; }

      /* ===== MG v4: sala real + presentador recortado como capa de oclusión =====
         Capas: cámara 0 (la sala real, siempre visible) · #atras (gráficos DETRÁS del presentador) 3 ·
         #pres (presentador recortado, mismo transform que la cámara) 4 · #frente (gráficos delante) 5 ·
         grano 40. Todo lo que escala la cámara usa la clase .cam (cámara + recorte). */
      .cam { position: absolute; inset: 0; transform-origin: var(--cara-x) var(--ojos); }
      #cam { z-index: 0; }
      #pres { z-index: 4; opacity: 0; }
      .cam video { position: absolute; inset: 0; width: 1080px; height: 1920px; object-fit: cover; }
      /* REGLA: la sala real se ve SIEMPRE. Sin placa oscura ni viñeta. El recorte del presentador es solo capa de oclusión.
         Legibilidad sobre la pared clara: tipografía en Negro tinta con halo claro, palabra clave en bloque ámbar (.hl), trazos con contorno tinta, placas locales. */
      #atras { z-index: 3; } #frente { z-index: 5; }
      .esc { position: absolute; inset: 0; opacity: 0; }
      .esc svg { position: absolute; left: 0; top: 0; width: 1080px; height: 1920px; overflow: visible; }
      #grano { position: absolute; inset: -256px; z-index: 40; pointer-events: none; opacity: 0.10; mix-blend-mode: overlay;
        background: url("mg/grano.png") 0 0 / 512px 512px; }
      .msk { display: block; overflow: hidden; padding-top: 0.16em; margin-top: -0.16em; white-space: nowrap; }
      .kick { position: absolute; left: 60px; top: 236px; font: 500 40px/1 "Plex Mono", monospace; letter-spacing: 0.1em; text-transform: uppercase; color: var(--tinta); white-space: nowrap; text-shadow: 0 0 14px rgba(255,255,255,0.7); }
      .big { position: absolute; left: 60px; width: 880px; text-align: center; white-space: nowrap;
        color: var(--tinta); text-shadow: 0 0 26px rgba(255,255,255,0.55); }
      .hl { display: inline-block; background: var(--ambar); color: var(--tinta); padding: 0.04em 0.14em 0; text-shadow: none; box-shadow: 0 10px 30px rgba(11,13,16,0.28); }


      .chipm { position: absolute; padding: 12px 22px 12px 20px; background: rgba(23,27,33,0.94); border-left: 6px solid var(--ambar);
        font: 500 44px/1.15 "Plex Mono", monospace; letter-spacing: 0.08em; text-transform: uppercase; color: var(--hueso); white-space: nowrap; opacity: 0; }
      .chipm.on { background: var(--ambar); color: var(--tinta); border-left-color: var(--tinta); }
      .rd { fill: none; stroke-linecap: round; stroke-linejoin: round; }
      .halo { fill: none; stroke: rgba(255,255,255,0.8); stroke-linecap: round; stroke-linejoin: round; }
      .mt { font: 500 40px/1 "Plex Mono", monospace; letter-spacing: 0.04em; text-transform: uppercase; color: var(--tinta); white-space: nowrap; text-shadow: 0 0 12px rgba(255,255,255,0.9), 0 0 4px rgba(255,255,255,0.9); position: absolute; opacity: 0; }
      .dt { fill: #fff; stroke: var(--tinta); stroke-width: 5; }
      #contador { position: absolute; left: 60px; top: 218px; z-index: 3; opacity: 0;
        font: 500 44px/1 "Plex Mono", monospace; letter-spacing: 0.08em; color: var(--tinta); white-space: nowrap; text-shadow: 0 0 14px rgba(255,255,255,0.7); }

      .anton { font-family: "Anton", sans-serif; font-weight: 400; text-transform: uppercase; line-height: 0.95; letter-spacing: 0.005em; }
      .anton .l { display: block; white-space: nowrap; }
      .anton .p { display: inline-block; }
      .ambar { color: var(--ambar); }
      #titulo { position: absolute; left: 60px; width: 880px; top: 285px; z-index: 7; font-size: 112px; }
      #pregunta { position: absolute; left: 60px; width: 880px; top: 290px; z-index: 3; font-size: 100px; opacity: 0; color: var(--tinta); text-shadow: 0 0 26px rgba(255,255,255,0.55); }
      #pregunta .l { margin-bottom: 6px; }

      #lt { position: absolute; left: 60px; top: 1140px; z-index: 6; opacity: 0; display: flex; flex-direction: column; gap: 10px;
        padding: 20px 34px 22px 30px; background: rgba(23,27,33,0.9); border-left: 6px solid var(--ambar); }
      #lt .disc { font: 500 44px/1 "Plex Mono", monospace; letter-spacing: 0.08em; color: var(--acero); white-space: nowrap; }
      #lt .nom { font: 700 56px/1 "Inter", sans-serif; letter-spacing: 0.01em; color: var(--hueso); white-space: nowrap; }

      /* 84 px/800 con contorno; palabra activa a opacidad 1, resto 0.6 */
      #subs { position: absolute; left: 70px; right: 140px; bottom: 470px; height: 320px; z-index: 20; }
      .sg { position: absolute; left: 0; right: 0; bottom: 0; display: flex; flex-wrap: wrap; justify-content: center; align-content: flex-end;
        gap: 0 0.24em; font: 800 84px/1.18 "Inter", sans-serif; color: var(--hueso); text-align: center; opacity: 0;
        -webkit-text-stroke: 7px var(--tinta); paint-order: stroke fill; text-shadow: 0 4px 14px rgba(11,13,16,0.85); }
      .sg span { opacity: 0.6; }
      .sg .k { color: var(--ambar); }
      /* línea de avance ámbar ("el camino") */
      #prog { position: absolute; left: 60px; top: 196px; width: 880px; height: 6px; z-index: 8;
        background: var(--ambar); transform-origin: 0 50%; transform: scaleX(0); }

      #cta { z-index: 30; }
      /* cierre sobre la cámara (sin negro), la pregunta sigue arriba, logo debajo */
      #cta .fondo { position: absolute; left: 60px; width: 960px; top: 1390px; height: 250px; opacity: 0; background: rgba(23,27,33,0.95);
        border-top: 8px solid var(--ambar); box-shadow: 0 26px 60px rgba(11,13,16,0.4); }
      #cta .logo { position: absolute; left: 60px; width: 960px; top: 1418px; display: flex; flex-direction: column; align-items: center; opacity: 0; }
      #cta .logo .anton { font-size: 68px; text-align: center; color: var(--hueso); white-space: nowrap; }
      #cta .camino { position: relative; width: 600px; height: 40px; margin-top: 14px; }
      #cta .camino i { position: absolute; left: 0; top: 17px; width: 572px; height: 6px; background: var(--ambar); transform-origin: 0 50%; }
      #cta .camino b { position: absolute; right: 0; top: 6px; width: 28px; height: 28px; border-radius: 50%; background: var(--ambar); }
      #cta .sigue { margin-top: 18px; text-align: center; font: 500 40px/1 "Plex Mono", monospace; letter-spacing: 0.08em; color: var(--hueso); white-space: nowrap; }


      /* FICHA: estilos del título y del objeto de esta pieza */
      #tit .big { text-align: left; font-size: 112px; }

    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="__TOTAL__" data-width="1080" data-height="1920">

      <div id="cam" class="cam"><video id="camara" class="clip" src="clips/camara.mp4" muted playsinline data-start="0" data-duration="__TOTAL__" data-track-index="0"></video></div>
      
      <!-- ATRÁS: todo lo que vive detrás del presentador, sobre la sala real -->
      <div id="contador">EP NN · TEMA</div><!-- FICHA -->
      <div id="pregunta" class="anton">
        <span class="l">¿PRIMERA LÍNEA</span><!-- FICHA: 3 líneas máximo -->
        <span class="l"><span class="hl">PALABRA CLAVE?</span></span>
      </div>
      <div id="atras" class="capa">
        <!-- FICHA título: compuesto y legible en el cuadro 0 (es la portada) -->
        <div id="tit" class="esc">
          <div class="big anton" style="top:290px">PRIMERA LÍNEA</div>
          <div class="big anton" style="top:400px">DEL GANCHO</div>
        </div>
        <!-- FICHA objeto de la metáfora: un <div id="…" class="esc"> con su <svg viewBox="0 0 1080 1920"> y sus textos .big/.mt -->
      </div>

      <!-- PRESENTADOR recortado (hyperframes remove-background sobre clips/camara.mp4; borde erosionado 2 px) -->
      <div id="pres" class="cam"><video id="presv" class="clip" src="clips/presentador-alpha.webm" muted playsinline data-start="0" data-duration="__TOTAL__" data-track-index="1"></video></div>

      <!-- FRENTE: gráficos delante del presentador -->
      <div id="frente" class="capa">
        <!-- FICHA chips: <div class="chipm" id="ch1" style="left:60px;top:300px">ETIQUETA</div> -->
      </div>

      <div id="grano"></div>

      <div id="prog"></div>
      <div id="lt"><span class="disc">ESPECIALIDAD</span><span class="nom">NOMBRE APELLIDO</span></div>

      <div id="subs" class="clip" data-start="0" data-duration="__TOTAL__" data-track-index="8" data-track-kind="captions">
        __SUBS__
      </div>

      <div id="cta" class="capa clip" data-start="__SC_START__" data-duration="__SC_DUR__" data-track-index="9">
        <div class="fondo"></div>
        <div class="logo">
          <div class="anton"><span class="l">NOMBRE DE LA SERIE</span></div>
          <div class="camino"><i></i><b></b></div>
          <div class="sigue">SÍGUEME PARA MÁS EPISODIOS</div>
        </div>
      </div>

      __AUDIO__
      <!-- SFX: NO editar a mano. Lista en proyecto/sfx.txt -> `python3 herramientas/video/sfx.py <pieza>/proyecto` reescribe este bloque. -->
      <!-- SFX:INICIO -->
      <!-- SFX:FIN -->
    </div>

    <script>
      const SCN = __SCN__;
      const GROUPS = __GROUPS__;
      const WORDS = __WORDS__;
      const TOTAL = __TOTAL__;
      const T = (k, d) => SCN[k].start + d;
      const nrm = (w) => w.toLowerCase().normalize("NFKD").replace(/[̀-ͯ]/g, "").replace(/[^a-z0-9]/g, "");
      // W·(1, "palabra", n): momento en que se dice la n-ésima aparición (build.py valida cada llamada, también en comentarios)
      const W = (k, w, nth = 0) => WORDS[k].filter((x) => x[0] === nrm(w))[nth][1];
      const N = Object.keys(SCN).length;
      const CTA = SCN[N].clip;
      const tl = gsap.timeline({ paused: true });
      const E_IN = "power3.out", E_OUT = "power2.in";

      // ---------- componentes base ----------
      const aparece = (sel, t, d = 0.25) => tl.fromTo(sel, { opacity: 0, y: 24 }, { opacity: 1, y: 0, duration: d, ease: E_IN }, t);
      const sale = (sel, t, d = 0.3) => tl.to(sel, { opacity: 0, y: -16, duration: d, ease: E_OUT }, t);
            const pregunta = (t) => { tl.fromTo("#pregunta .l", { opacity: 0, y: 30 }, { opacity: 1, y: 0, duration: 0.3, stagger: 0.08, ease: E_IN }, t); tl.set("#pregunta", { opacity: 1 }, t); };
      const dibuja = (sel, t, d = 0.35, st = 0.04) =>
        tl.fromTo(sel, { strokeDasharray: 1000, strokeDashoffset: 1000 }, { strokeDashoffset: 0, duration: d, stagger: st, ease: "power2.inOut" }, t);   // pathLength 1000: con 1 el trazo no avanza cuadro a cuadro, aparece de golpe
      // letras(sel): parte el texto en un <span> por letra (para máquina de escribir y entradas por letra)
      const letras = (sel, bloque) => gsap.utils.toArray(sel).flatMap((el) => { const tx = el.textContent; el.textContent = "";
        return [...tx].map((c) => { const sp = document.createElement("span"); sp.textContent = c; if (bloque) { sp.style.display = "inline-block"; if (c === " ") sp.style.width = "0.28em"; }
          el.appendChild(sp); return sp; }); });

      // ---------- MG v4: cámara ----------
      // camA(t, s): corte seco de escala · camD(a, b, s): deriva lenta hasta s · sacude(t, amp): golpe de 5 cuadros (cámara + recorte + gráficos juntos; solo con escala ≥ 1.04 para no enseñar bordes)
      const camA = (t, sc) => tl.set(".cam", { scale: sc }, t);
      const camD = (a, b, sc) => tl.to(".cam", { scale: sc, duration: b - a, ease: "none" }, a);
      const sacude = (t, k = 10) => tl.to(".cam, #atras", { keyframes: [{ x: k, y: -k * 0.6 }, { x: -k * 0.8, y: k * 0.5 }, { x: k * 0.5, y: k * 0.3 }, { x: -k * 0.25, y: -k * 0.15 }, { x: 0, y: 0 }], duration: 0.17, ease: "none" }, t);
      // ---------- MG v4: capa de oclusión, grano ----------
      // capa(a, b): enciende el recorte del presentador (oclusión) entre a y b. La sala real no se toca.
      const capa = (a, b) => {
        if (a <= 0) tl.set("#pres", { opacity: 1 }, 0); else { tl.set("#pres", { opacity: 1 }, a - 0.05); }
        if (b) cuarto(b);
      };
      const cuarto = (b) => { tl.set("#pres", { opacity: 0 }, b + 0.08); };
      const esc = (sel, a, b) => { tl.set(sel, { opacity: 1 }, a); if (b) tl.to(sel, { opacity: 0, duration: 0.18, ease: "none" }, b - 0.18); };
      for (let i = 0, n = Math.floor(TOTAL * 15); i < n; i++) tl.set("#grano", { x: (i * 137) % 256, y: (i * 89) % 256 }, i / 15);   // grano: salta cada 2 cuadros
      const lt = (t) => { tl.fromTo("#lt", { opacity: 1, clipPath: "inset(0 100% 0 0)" }, { opacity: 1, clipPath: "inset(0 0% 0 0)", duration: 0.4, ease: E_IN }, t);
        tl.fromTo("#lt span", { x: -40 }, { x: 0, duration: 0.45, stagger: 0.06, ease: E_IN }, t); sale("#lt", t + 3.3); };
      const chip = (sel, t, fin) => { tl.fromTo(sel, { opacity: 1, clipPath: "inset(0 100% 0 0)" }, { opacity: 1, clipPath: "inset(0 0% 0 0)", duration: 0.28, ease: E_IN }, t); if (fin) tl.to(sel, { opacity: 0, duration: 0.2 }, fin); };

      const w = (p, n) => W(1, p, n);

      // ---------- subtítulos ----------
      // FICHA: claves (sin acentos; frases largas primero; una por bloque)
      const CLAVES = [];
      // FICHA: ventanas sin ámbar en subtítulos (mientras dura el matiz en rojo: ámbar y rojo nunca juntos): [[t0, fin]]
      const SIN_AMBAR = [];
      GROUPS.forEach((g, i) => {
        const spans = [...document.querySelectorAll("#sg" + i + " span")];
        const ws = spans.map((s) => nrm(s.textContent));
        for (const c of SIN_AMBAR.some(([a, b]) => g.s < b && g.e > a) ? [] : CLAVES) {
          const cw = c.split(" "), at = ws.findIndex((_, j) => cw.every((x, q) => ws[j + q] === x));
          if (at >= 0) { cw.forEach((_, q) => spans[at + q].classList.add("k")); break; }
        }
        // entra por corte con pop; cada palabra pasa a opacidad 1 al decirse (g.w = tiempos por palabra de build.py)
        tl.set("#sg" + i, { opacity: 1 }, g.s);
        tl.fromTo("#sg" + i, { scale: 0.94 }, { scale: 1, duration: 0.08, ease: "power2.out" }, g.s);
        spans.forEach((s, j) => tl.set(s, { opacity: 1 }, Math.max(g.s, g.w[j].s)));
        tl.set("#sg" + i, { opacity: 0 }, Math.max(g.e, g.s + 0.12));   // nunca antes de entrar (bloques muy cortos de whisper.cpp)
      });

      // ---------- avance + tarjeta CTA final (0.9 s sobre la cámara; termina en la escala del cuadro 0 para el loop) ----------
      tl.fromTo("#prog", { scaleX: 0 }, { scaleX: 1, duration: CTA, ease: "none" }, 0);
      tl.set("#subs", { opacity: 0 }, CTA);
      tl.fromTo("#cta .fondo", { opacity: 1, clipPath: "inset(0 100% 0 0)" }, { opacity: 1, clipPath: "inset(0 0% 0 0)", duration: 0.2, ease: E_IN }, CTA);
      tl.fromTo("#cta .logo", { opacity: 0, y: 20 }, { opacity: 1, y: 0, duration: 0.2, ease: E_IN }, CTA);
      tl.fromTo("#cta .camino i", { scaleX: 0 }, { scaleX: 1, duration: 0.4, ease: "power2.inOut" }, CTA + 0.1);
      tl.fromTo("#cta .camino b", { scale: 0 }, { scale: 1, duration: 0.2, ease: E_IN }, CTA + 0.45);
      tl.to(".cam", { scale: 1.14, duration: 0.3, ease: "power2.in" }, TOTAL - 0.3);

      // ================= FICHA: momentos de la pieza =================
      // Anclas: w("palabra", n) = segundo en que se dice la n-ésima aparición (desde 0). Las palabras están en TIEMPOS.json.
      // Escena detrás de la cabeza: capa(t0, fin) enciende el recorte; luego la función propia de la pieza con sus anclas.
      capa(0, 2.8);
      tl.set("#tit, #contador", { opacity: 1 }, 0);
      sale("#tit", 2.5); sale("#contador", 2.5);
      lt(3.0);
      // Al empezar la última frase dicha, para que la pregunta dure al menos 3 s:
      capa(CTA - 1.2); pregunta(CTA - 1.2);

      window.__timelines["main"] = tl;
    </script>
  </body>
</html>
