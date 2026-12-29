<!doctype html>
<!-- EJEMPLO TERMINADO: palanca de freno de mano (MG v4: sala real + presentador recortado como capa de oclusión). 1080×1920, 30 fps, HyperFrames 0.8.229.
     index.html es GENERADO: editar index.tpl y correr `python3 $H/build.py <pieza>/proyecto`. Lo que cambia por pieza está marcado con «FICHA».
     Capas (z-index): cámara 0 · b-roll 1 · #atras 3 (gráficos DETRÁS del presentador) · #pres 4 (recorte) · #frente 5 · lower third 6 · título/pregunta 7 ·
     contador 8 · subtítulos 20 · flash/barrido 26 · tarjeta CTA 30 · grano 40. Zona segura: x 60–940, y 220–1440; subtítulos en y 1350–1440.
     REGLA DEL CLIENTE: la sala real se ve SIEMPRE (nada de fondo oscuro, velo ni viñeta). Legibilidad: tinta con halo, bloque ámbar `.hl`, doble trazo `.bajo`, placas locales.
     Cada componente (bloque «COMPONENTE») tiene markup con id fijo y una función; se usa UNA vez por pieza; una pieza borra el markup de los que no usa. -->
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


      /* ===== palanca del freno de mano + testigos ===== */
      #pt .big { text-align: left; font-size: 112px; color: var(--tinta); text-shadow: 0 0 26px rgba(255,255,255,0.6); }
      #pt .mk { position: absolute; height: 14px; background: var(--tinta); opacity: 0.55; transform-origin: 0 50%; }
      #pal .big { font-size: 110px; color: var(--tinta); text-shadow: 0 0 26px rgba(255,255,255,0.6); }
      #pal .mt { left: 560px; }
      #pal .tx { font: 500 40px/1 "Plex Mono", monospace; fill: var(--tinta); text-anchor: middle; }
      #pill { position: absolute; left: 120px; top: 250px; width: 840px; height: 190px; padding: 18px 30px 0; background: var(--grafito); border: 5px solid var(--tinta); border-radius: 40px; box-shadow: 0 16px 36px rgba(11,13,16,0.45); opacity: 0; }
      #pill .anton { font-size: 104px; color: var(--hueso); text-align: left; }
      #pill .m { color: var(--rojo); }
      #pill .sub { margin-top: 8px; font: 500 40px/1 "Plex Mono", monospace; letter-spacing: 0.02em; color: var(--hueso); white-space: nowrap; text-transform: uppercase; }
      #mf5 { font-size: 130px; top: 250px; color: var(--tinta); text-shadow: 0 0 26px rgba(255,255,255,0.6); opacity: 0; }

    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="__TOTAL__" data-width="1080" data-height="1920">

      <div id="cam" class="cam"><video id="camara" class="clip" src="clips/camara.mp4" muted playsinline data-start="0" data-duration="__TOTAL__" data-track-index="0"></video></div>
      
      <!-- ATRÁS: todo lo que vive detrás del presentador, sobre la sala real -->
      <div id="contador">EP NN · EL FRENO DE MANO</div>
      <div id="pregunta" class="anton">
        <span class="l">¿QUÉ TE QUITA</span>
        <span class="l"><span class="hl">EL FRENO?</span></span>
        <span class="l">¿SUEÑO, ESTRÉS, IRA?</span>
      </div>
      <div id="atras" class="capa">
        <!-- ===== COMPONENTE frenazo (título) ===== -->
        <div id="pt" class="esc">
          <div class="big anton" id="l1" style="top:262px;left:60px;width:880px">EL FRENO DE MANO</div>
          <div class="big anton" id="l2" style="top:372px;left:60px;width:880px">DE TUS IMPULSOS</div>
          <i class="mk" id="mk1" style="left:850px;top:308px;width:230px"></i><i class="mk" id="mk2" style="left:800px;top:418px;width:280px"></i>
          <svg viewBox="0 0 1080 1920" style="position:absolute;left:0;top:0;width:1080px;height:1920px"><g id="tp" style="opacity:0"><circle cx="936" cy="316" r="36" fill="#F5B301" stroke="#0B0D10" stroke-width="6" /><text x="936" y="330" style="font:700 40px 'Plex Mono',monospace;text-anchor:middle;fill:#0B0D10">P</text></g></svg>
        </div>
        <!-- ===== COMPONENTE palanca y testigos ===== -->
        <div id="pal" class="esc">
          <svg viewBox="0 0 1080 1920">
            <rect x="96" y="556" width="150" height="74" rx="8" fill="#171B21" stroke="#0B0D10" stroke-width="5" />
            <path class="halo ah" pathLength="1000" style="stroke-width:16" d="M360 560 A200 200 0 0 0 330 454" /><path class="rd ai" pathLength="1000" style="stroke:#0B0D10;stroke-width:6" d="M360 560 A200 200 0 0 0 330 454" />
            <path class="rd" style="stroke:#0B0D10;stroke-width:6" d="M340 560 L376 560" /><circle class="tt tt0" cx="390" cy="560" r="9" fill="#F5B301" stroke="#0B0D10" stroke-width="3" style="opacity:0" /><path class="rd" style="stroke:#0B0D10;stroke-width:6" d="M337 529 L373 522" /><circle class="tt tt1" cx="387" cy="520" r="9" fill="#F5B301" stroke="#0B0D10" stroke-width="3" style="opacity:0" /><path class="rd" style="stroke:#0B0D10;stroke-width:6" d="M329 498 L363 486" /><circle class="tt tt2" cx="376" cy="481" r="9" fill="#F5B301" stroke="#0B0D10" stroke-width="3" style="opacity:0" /><path class="rd" style="stroke:#0B0D10;stroke-width:6" d="M316 470 L347 452" /><circle class="tt tt3" cx="359" cy="445" r="9" fill="#F5B301" stroke="#0B0D10" stroke-width="3" style="opacity:0" />
            <path class="rd cb cb0" pathLength="1000" data-sag="M190 576 C 420 686 640 726 812 506" style="stroke:#0B0D10;stroke-width:11" d="M190 576 C 420 600 640 520 812 436" /><path class="rd cb cb1" pathLength="1000" data-sag="M190 590 C 420 700 640 740 812 516" style="stroke:#0B0D10;stroke-width:11" d="M190 590 C 420 614 640 528 812 446" /><path class="rd cb cb2" pathLength="1000" data-sag="M190 604 C 420 714 640 754 812 526" style="stroke:#0B0D10;stroke-width:11" d="M190 604 C 420 628 640 536 812 456" />
            <circle class="disc" cx="880" cy="430" r="70" fill="#171B21" stroke="#0B0D10" stroke-width="6" style="opacity:0" /><circle class="disc" cx="880" cy="430" r="36" fill="none" stroke="#F2EDE4" stroke-width="5" style="opacity:0" />
            <g id="lev">
              <path class="rd" style="stroke:#0B0D10;stroke-width:32" d="M160 560 H560" /><path class="rd" style="stroke:#F2EDE4;stroke-width:14" d="M160 560 H560" />
              <path class="rd" style="stroke:#0B0D10;stroke-width:62" d="M480 560 H560" /><path class="rd" style="stroke:#F5B301;stroke-width:46" d="M480 560 H560" />
              <circle cx="548" cy="560" r="9" fill="#0B0D10" />
            </g>
            <circle cx="160" cy="560" r="22" fill="#F5B301" stroke="#0B0D10" stroke-width="6" />
            <g class="ti tiP" style="opacity:0"><circle class="lp" cx="680" cy="596" r="38" fill="rgba(23,27,33,0.88)" stroke="#0B0D10" stroke-width="5" /><text x="680" y="610" style="font:700 40px 'Plex Mono',monospace;text-anchor:middle;fill:#F2EDE4">P</text></g>
            <g class="ti tiT" style="opacity:0"><path class="lt" d="M780 556 L820 628 L740 628 Z" fill="rgba(23,27,33,0.88)" stroke="#0B0D10" stroke-width="5" stroke-linejoin="round" /><text x="780" y="617" style="font:700 36px 'Plex Mono',monospace;text-anchor:middle;fill:#F2EDE4">!</text></g>
            <g class="ti tiB" style="opacity:0"><rect class="lb" x="848" y="578" width="64" height="36" rx="5" fill="rgba(23,27,33,0.88)" stroke="#0B0D10" stroke-width="5" /><rect x="912" y="588" width="8" height="16" fill="#0B0D10" /></g>
          </svg>
          <div class="big anton" id="lf" style="top:236px;opacity:0">LÓBULO FRONTAL</div>
          <div class="mt" id="r1" style="top:372px;opacity:0">EMPATÍA</div><div class="mt" id="r2" style="top:414px;opacity:0">PACIENCIA</div>
          <div class="mt" id="r3" style="top:456px;opacity:0">MEDIR</div><div class="mt" id="r4" style="top:498px;opacity:0">CONSECUENCIAS</div>
          <div class="mt" id="r5" style="left:740px;top:548px;opacity:0">ANTES DE</div><div class="mt" id="r6" style="left:740px;top:592px;opacity:0">ACTUAR</div>
          <div class="mt" id="c1" style="left:60px;top:250px;opacity:0">TRAUMA NO RESUELTO</div><div class="mt" id="c2" style="left:60px;top:250px;opacity:0">ESTRÉS CRÓNICO</div><div class="mt" id="c3" style="left:60px;top:250px;opacity:0">FALTA DE SUEÑO</div>
          <div class="mt" id="c4" style="left:60px;top:322px;opacity:0">AMÍGDALA · ALARMA</div>
          <div class="mt" id="c5" style="left:60px;top:250px;opacity:0">SALUD MENTAL</div><div class="mt" id="c6" style="left:60px;top:296px;opacity:0">REGULAR EL ESTRÉS</div>
          <div class="big anton" id="mf5">MENTE FRÍA</div>
        </div>
        <div id="pill"><div class="anton">NO ES <span class="m">DESTINO</span></div><div class="sub">SE PUEDE CUIDAR · NO ES UN LUJO</div></div>
      </div>

      <!-- PRESENTADOR recortado (hyperframes remove-background sobre clips/camara.mp4; borde erosionado 2 px) -->
      <div id="pres" class="cam"><video id="presv" class="clip" src="clips/presentador-alpha.webm" muted playsinline data-start="0" data-duration="__TOTAL__" data-track-index="1"></video></div>

      <!-- FRENTE: gráficos delante del presentador -->
      <div id="frente" class="capa">
        <div class="chipm" id="ch1" style="left:60px;top:300px">LÓBULO FRONTAL</div>
        <div class="chipm" id="ch2" style="left:60px;top:236px">PUEDE PERDER CONECTIVIDAD</div>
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
          <div class="sigue">SÍGUEME PARA MÁS EPISODIOS</div><!-- FICHA: título del episodio siguiente -->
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
      const flash = () => {};   // sin destello (cada pieza tiene su transición)
      // capa(a, b): enciende el recorte del presentador (oclusión) entre a y b, con destello. La sala real no se toca.
      const capa = (a, b) => {
        if (a <= 0) tl.set("#pres", { opacity: 1 }, 0); else { flash(a, 0.3); tl.set("#pres", { opacity: 1 }, a - 0.05); }
        if (b) cuarto(b);
      };
      const cuarto = (b) => { flash(b, 0.25); tl.set("#pres", { opacity: 0 }, b + 0.08); };
      const esc = (sel, a, b) => { tl.set(sel, { opacity: 1 }, a); if (b) tl.to(sel, { opacity: 0, duration: 0.18, ease: "none" }, b - 0.18); };
      for (let i = 0, n = Math.floor(TOTAL * 15); i < n; i++) tl.set("#grano", { x: (i * 137) % 256, y: (i * 89) % 256 }, i / 15);   // grano: salta cada 2 cuadros
      const lt = (t) => { tl.fromTo("#lt", { opacity: 1, clipPath: "inset(0 100% 0 0)" }, { opacity: 1, clipPath: "inset(0 0% 0 0)", duration: 0.4, ease: E_IN }, t);
        tl.fromTo("#lt span", { x: -40 }, { x: 0, duration: 0.45, stagger: 0.06, ease: E_IN }, t); sale("#lt", t + 3.3); };
      const chip = (sel, t, fin) => { tl.fromTo(sel, { opacity: 1, clipPath: "inset(0 100% 0 0)" }, { opacity: 1, clipPath: "inset(0 0% 0 0)", duration: 0.28, ease: E_IN }, t); if (fin) tl.to(sel, { opacity: 0, duration: 0.2 }, fin); };

      const w = (p, n) => W(1, p, n);

      // ---------- subtítulos ----------
      // FICHA: claves (sin acentos; frases largas primero; una por bloque)
      const CLAVES = ["freno de mano", "lobulo frontal", "empatia", "paciencia", "trauma", "estres cronico", "falta de sueno", "destino"];
      // FICHA: ventanas sin ámbar en subtítulos (mientras dura el matiz en rojo: ámbar y rojo nunca juntos): [[t0, fin]] de matizCinetico
      const SIN_AMBAR = [[29.2, 32.4]];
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

      // ================= FICHA · LA PALANCA DEL FRENO DE MANO + TESTIGOS =================
      // Matices: PUEDE PERDER CONECTIVIDAD (chip) y NO ES DESTINO / SE PUEDE CUIDAR (pantalla de tablero, rojo). Foco suave: cámara ≤ 1.05.
      // Verbo: derrapa(sel, t). Transición: frena(t) = camD rápido 1.00 → 1.05 y alto seco.
      const frena = (t) => tl.fromTo(".cam", { scale: 1.0 }, { scale: 1.05, duration: 0.2, ease: "power2.out" }, t);
      const derrapa = (sel, t) => tl.fromTo(sel, { x: 160, opacity: 0, filter: "blur(8px)" }, { x: 0, opacity: 1, filter: "blur(0px)", duration: 0.18, ease: "power4.out" }, t);
      const apaga = (sel, t) => tl.set(sel, { opacity: 0 }, t);
      const clic = (t, deg, i) => { tl.to("#lev", { rotation: -deg, svgOrigin: "160 560", duration: 0.14, ease: "power2.out" }, t); if (i != null) tl.to("#pal .tt" + i, { opacity: 1, duration: 0.05 }, t); };
      const luz = (sel, t, on, color = "#F5B301") => tl.to(sel, { fill: on ? color : "rgba(23,27,33,0.88)", duration: 0.06 }, t);
      const sacudeCam = (t, k = 9) => tl.to(".cam", { keyframes: [{ x: k, y: -k * 0.6 }, { x: -k * 0.8, y: k * 0.5 }, { x: k * 0.5, y: k * 0.3 }, { x: -k * 0.25, y: -k * 0.15 }, { x: 0, y: 0 }], duration: 0.2, ease: "none" }, t);

      // frenazoTitulo(): el título da un tirón de inercia, las marcas de frenada se acortan y se enciende el testigo (P) al decir «mano»
      const frenazoTitulo = (tMano) => {
        tl.set("#pt, #contador", { opacity: 1 }, 0);
        tl.fromTo("#l1, #l2", { x: -28, skewX: 8 }, { x: 0, skewX: 0, duration: 0.17, ease: "power3.out", immediateRender: false }, 0.2);
        tl.set("#l1, #l2", { x: 0, skewX: 0 }, 0.01);
        tl.to("#mk1, #mk2", { scaleX: 0.3, duration: 0.35, ease: "power3.out" }, 0.2);
        tl.fromTo("#tp", { opacity: 0, scale: 0.4, svgOrigin: "936 316" }, { opacity: 1, scale: 1, duration: 0.15, ease: "back.out(2)" }, tMano);
        tl.to("#pt .big, #pt .mk", { opacity: 0, y: -30, duration: 0.25, ease: E_OUT }, 2.5);
        tl.to("#tp", { opacity: 0, duration: 0.2 }, 2.55);
        sale("#contador", 2.5); tl.set("#pt", { opacity: 0 }, 2.85);
      };
      // palanca(a, b, A): dibuja la palanca con su sector y sube un diente por función
      const palanca = (a, b, A) => {
        esc("#pal", a, b);
        dibuja("#pal .ah, #pal .ai", a + 0.05, 0.5, 0);
        derrapa("#lf", A.lobulo);
        [["#r1", A.empatia, 10, 1], ["#r2", A.paciencia, 20, 2], ["#r3", A.medir, 30, 3]].forEach(([s, t, d, i]) => { derrapa(s, t - 0.05); clic(t, d, i); });
        derrapa("#r4", A.consecuencias - 0.05);
        tl.set("#r1, #r2, #r3, #r4, #lf", { opacity: 0 }, 11.65);
        tl.fromTo("#pal .tiP", { opacity: 0 }, { opacity: 1, duration: 0.1 }, A.antes);
        luz("#pal .lp", A.antes, true);
        derrapa("#r5", A.antes); derrapa("#r6", A.antes + 0.1);
        tl.set("#r5, #r6", { opacity: 0 }, 11.65);
      };
      // cable(t, A): aparece el cable de tres hilos hasta el disco; se rompen o adelgazan con cada carga, se afloja y luego se vuelve a trenzar
      const cable = (t, A) => {
        tl.fromTo("#pal .disc", { opacity: 0 }, { opacity: 1, duration: 0.15, stagger: 0.05 }, t);
        dibuja("#pal .cb", t, 0.45, 0.1);
        const cb = gsap.utils.toArray("#pal .cb");
        const rompe = (i, tt, lab) => { tl.set(cb[i], { strokeDasharray: "470 70 460", strokeDashoffset: 0, opacity: 0.6 }, tt);
          if (lab) { if (i) tl.set("#c" + i, { opacity: 0 }, tt - 0.04); derrapa("#c" + (i + 1), tt - 0.05); } };
        rompe(0, A.trauma, true); rompe(1, A.estres, true);
        tl.to(cb[2], { strokeWidth: 5, duration: 0.5 }, A.falta); tl.set("#c2", { opacity: 0 }, A.falta - 0.04); derrapa("#c3", A.falta - 0.05);
        tl.set("#c3", { opacity: 0 }, A.pierde - 0.05);
        cb.forEach((el, i) => tl.to(el, { attr: { d: el.dataset.sag }, duration: 0.6, ease: "power2.inOut" }, A.pierde + 0.1));
      };
      const testigos = (A) => {
        tl.fromTo("#pal .tiT, #pal .tiB", { opacity: 0 }, { opacity: 1, duration: 0.15, stagger: 0.1 }, A.radar);
        [0, 1, 2, 3].forEach((k) => luz("#pal .lt", A.alarma + 0.15 * k * 2, true));
        [0, 1, 2, 3].forEach((k) => luz("#pal .lt", A.alarma + 0.15 + 0.3 * k, false));
        tl.set("#c4", { opacity: 0 }, 0); derrapa("#c4", A.alarma - 0.05);
        [0, 1].forEach((k) => { luz("#pal .lt", A.agota + 0.6 * k, true); luz("#pal .lt", A.agota + 0.3 + 0.6 * k, false); });
        luz("#pal .lt", A.agota + 1.2, true, "#5C636D");
        tl.set("#c4", { opacity: 0 }, A.agota + 1.2);
      };
      const mantenimiento = (A) => {
        const cb = gsap.utils.toArray("#pal .cb");
        [[0, A.salud, "#c5"], [1, A.regular, "#c6"]].forEach(([i, t, lab]) => {
          tl.fromTo(cb[i], { strokeDasharray: 1000, strokeDashoffset: 1000, opacity: 1 }, { strokeDashoffset: 0, duration: 0.4, ease: "none", immediateRender: false }, t);
          tl.to(cb[i], { attr: { d: cb[i].getAttribute("d") }, duration: 0.01 }, t); derrapa(lab, t - 0.05); });
        tl.to(cb[2], { attr: { d: cb[2].getAttribute("d") }, duration: 0.01 }, A.regular);
        cb.forEach((el) => tl.to(el, { attr: { d: el.getAttribute("d") }, duration: 0.5, ease: "power2.inOut" }, A.salud));
        tl.set("#c5, #c6", { opacity: 0 }, A.regular + 1.6);
      };

      // --- 0.0 título: frenazo con marcas ---
      frenazoTitulo(w("mano"));
      // --- 2.8 respiro: lower third y chip ---
      lt(3.0);
      chip("#ch1", w("lobulo"), 6.8);
      // --- 6.9 la palanca: una función por clic ---
      capa(11.9, 36.6);
      frena(6.9);
      palanca(6.9, 24.0, { lobulo: 6.95, empatia: w("empatia"), paciencia: w("paciencia"), medir: w("medir"), consecuencias: w("consecuencias"), antes: w("antes") });
      // --- 12.0 el cable de tres hilos ---
      frena(12.0);
      cable(12.05, { trauma: w("trauma"), estres: w("estres"), falta: w("falta"), pierde: w("pierde") });
      // --- 17.1 pierde conectividad: testigos ---
      frena(17.1);
      chip("#ch2", w("pierde"), 21.3);
      testigos({ radar: w("radar"), alarma: w("alarma"), agota: w("agota") });
      // golpe mayor: la palanca cae
      tl.to("#lev", { rotation: 0, svgOrigin: "160 560", duration: 0.25, ease: "power2.in" }, w("rompen"));
      luz("#pal .lp", w("rompen"), false);
      tl.to("#pal .tt1, #pal .tt2, #pal .tt3", { opacity: 0, duration: 0.1 }, w("rompen"));
      sacudeCam(w("rompen") + 0.2, 14);
      // --- 24.0 respiro ---
      // --- 26.2 mantenimiento: se vuelve a trenzar ---
      tl.set("#pal", { opacity: 1 }, 26.2);
      frena(26.2);
      mantenimiento({ salud: w("salud"), regular: w("regular") });
      // --- 29.2 matiz: pantalla del tablero ---
      frena(29.2);
      tl.to("#pill", { opacity: 0.3, duration: 0.05 }, 29.25); tl.to("#pill", { opacity: 0.7, duration: 0.05 }, 29.4); tl.to("#pill", { opacity: 1, duration: 0.05 }, 29.55);
      tl.to("#pill", { opacity: 0, duration: 0.2 }, 32.2);
      // --- 32.5 mente fría: tres clics y la palanca no se mueve cuando todo tiembla ---
      frena(32.5);
      derrapa("#mf5", w("mente") - 0.05);
      clic(w("mente"), 10); clic(w("fria"), 20); clic(w("cruzar"), 30);
      luz("#pal .lp", w("cruzar"), true);
      tl.to("#mf5", { opacity: 0, duration: 0.15 }, 36.4);
      sacudeCam(w("derrumba"), 12);
      tl.to("#pal", { opacity: 0, duration: 0.15 }, 36.5);
      pregunta(36.6);

      window.__timelines["main"] = tl;
    </script>
  </body>
</html>
