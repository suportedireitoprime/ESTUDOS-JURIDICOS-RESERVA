import React, { useCallback, useEffect, useRef, useState } from 'react'
import AtlasGlobe from './components/AtlasGlobe'
import { useAdaptiveQuality } from './hooks/useAdaptiveQuality'
import type { FocusRequest, FunctionId } from './types'
import './styles/atlas.css'

function usePrefersReducedMotion(): boolean {
  const [reduced, setReduced] = useState(
    () =>
      typeof window !== 'undefined' &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches,
  )
  useEffect(() => {
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)')
    const onChange = () => setReduced(mq.matches)
    mq.addEventListener('change', onChange)
    return () => mq.removeEventListener('change', onChange)
  }, [])
  return reduced
}

function spawnRipple(x: number, y: number) {
  const r = document.createElement('span')
  r.className = 'tap-ripple'
  r.style.left = `${x}px`
  r.style.top = `${y}px`
  document.body.appendChild(r)
  window.setTimeout(() => r.remove(), 750)
}

/**
 * Atlas limpo, regra 588: só o globo Three.js literal, a mão de
 * Têmis e os nós das funções nossas. Título, busca por leis ou
 * matérias e voltar são do Flutter. Sem terras laterais, sem
 * rodapé interno, sem menu embaixo, sem topo duplicado e sem
 * medidor na tela. Tocar num nó abre o destino na hora, com a
 * lei e o artigo escolhidos no Flutter.
 */
export default function AtlasJuridicoView() {
  const reducedMotion = usePrefersReducedMotion()
  const quality = useAdaptiveQuality()
  const [focusRequest, setFocusRequest] = useState<FocusRequest | null>(null)
  const [pulseId, setPulseId] = useState<FunctionId | null>(null)
  const pulseTimer = useRef<number | null>(null)

  useEffect(
    () => () => {
      if (pulseTimer.current !== null) window.clearTimeout(pulseTimer.current)
    },
    [],
  )

  const requestFunction = useCallback((id: FunctionId, el: HTMLElement) => {
    const rect = el.getBoundingClientRect()
    spawnRipple(rect.left + rect.width / 2, rect.top + rect.height / 2)
    setPulseId(id)
    setFocusRequest({ id, nonce: Date.now() })
    if (pulseTimer.current !== null) window.clearTimeout(pulseTimer.current)
    pulseTimer.current = window.setTimeout(() => setPulseId(null), 900)

    const mensagem = `atlas-funcao:${id}`
    const w = window as unknown as {
      AtlasBridge?: { postMessage: (m: string) => void }
    }
    w.AtlasBridge?.postMessage(mensagem)
    window.parent?.postMessage(mensagem, '*')
  }, [])

  const handleFocusDone = useCallback(() => {
    // O destino já abriu no toque. O fim do giro só encerra o foco.
  }, [])

  return (
    <div className="atlas-app">
      <AtlasGlobe
        focusRequest={focusRequest}
        onFocusDone={handleFocusDone}
        onMarkerClick={requestFunction}
        pulseId={pulseId}
        reducedMotion={reducedMotion}
        config={quality.config}
        dprCap={quality.dprCap}
      />
    </div>
  )
}
