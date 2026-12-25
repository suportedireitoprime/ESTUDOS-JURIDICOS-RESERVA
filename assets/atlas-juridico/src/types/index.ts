/** Tipos do Atlas limpo. Nada aqui conhece DOM ou Three.js. */

export type FunctionId =
  | 'flashcards'
  | 'ler-artigo'
  | 'questoes'
  | 'licao'
  | 'resumo'
  | 'lei-seca'
  | 'mapa'
  | 'chat'

export interface FunctionMeta {
  id: FunctionId
  label: string
  order: number
}

export interface MarkerDef {
  id: FunctionId
  label: string
  lat: number
  lon: number
}

/** Foco pedido ao globo ao tocar num nó, sem atrasar o destino. */
export interface FocusRequest {
  id: FunctionId
  nonce: number
}
