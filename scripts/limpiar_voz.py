#!/usr/bin/env python3
"""Limpieza de voz de la casa: ClearerVoice (MossFormer2_SE_48K) en ventanas de 4 s
que se enciman con fundido, 100 % limpio (ver LIMPIO).
Uso: ~/.venvs/clearvoice/bin/python limpiar_voz.py entrada.wav salida.wav
Entrada: wav mono 48 kHz. Salida: wav mono 48 kHz float, misma cantidad de muestras."""
import os, sys, tempfile
import numpy as np
import soundfile as sf

SR, VENTANA, PASO = 48000, 10.0, 9.5  # ventanas largas, encime de 0.5 s: con 50 % de encime el promedio de dos pasadas sonaba "doble" (v3)
LIMPIO = 1.0                          # 2026-11-21: el cliente eligió 100 % limpio (el 30 % original traía el eco de la sala); v2 = 0.7


def limpiar(orig, enhance):
    n, w, h = len(orig), int(VENTANA * SR), int(PASO * SR)
    acum, peso = np.zeros(n), np.zeros(n)
    f = w - h                                  # fundido corto solo en el encime (trapecio)
    rampa = np.ones(w); rampa[:f] = np.linspace(1e-3, 1, f); rampa[-f:] = np.linspace(1, 1e-3, f)
    for ini in range(0, max(n - w, 0) + h, h):
        seg = orig[ini:ini + w]
        if len(seg) == 0:
            break
        lim = enhance(seg)[:len(seg)]
        lim = np.pad(lim, (0, len(seg) - len(lim)))
        acum[ini:ini + len(seg)] += lim * rampa[:len(seg)]
        peso[ini:ini + len(seg)] += rampa[:len(seg)]
    limpio = acum / np.maximum(peso, 1e-9)
    return LIMPIO * limpio + (1 - LIMPIO) * orig


def main(ent, sal):
    orig, sr = sf.read(ent, dtype='float64')
    assert sr == SR and orig.ndim == 1, f'se espera mono {SR} Hz, llegó {sr} Hz ndim={orig.ndim}'
    ent, sal = os.path.abspath(ent), os.path.abspath(sal)
    os.chdir(os.path.expanduser('~/.venvs/clearvoice'))  # clearvoice busca checkpoints/ en el cwd
    from clearvoice import ClearVoice
    cv = ClearVoice(task='speech_enhancement', model_names=['MossFormer2_SE_48K'])
    tmp = tempfile.mkdtemp()

    def enhance(seg):
        p = os.path.join(tmp, 'v.wav')
        sf.write(p, seg, SR, subtype='FLOAT')
        out = np.asarray(cv(input_path=p, online_write=False), dtype='float64').reshape(-1)
        return out

    # autocomprobación: el modelo no debe desplazar la señal (sincronía con la cámara)
    prueba = orig[:int(VENTANA * SR)]
    if np.abs(prueba).max() > 1e-4:
        lim = enhance(prueba)[:len(prueba)]
        xc = np.fft.irfft(np.fft.rfft(lim, 2 * len(prueba)) * np.conj(np.fft.rfft(prueba, 2 * len(prueba))))
        lag = int(np.argmax(np.abs(np.concatenate([xc[-200:], xc[:201]])))) - 200
        assert lag == 0, f'el modelo desplaza la voz {lag} muestras'

    mix = limpiar(orig, enhance)
    assert len(mix) == len(orig)
    sf.write(sal, mix.astype('float32'), SR, subtype='FLOAT')
    print(f'ok {len(orig) / SR:.3f} s')


if __name__ == '__main__':
    main(*sys.argv[1:3])
