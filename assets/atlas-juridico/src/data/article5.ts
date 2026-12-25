import type { FunctionMeta, MarkerDef } from '../types'

/**
 * Atlas limpo, regra 588: somente as oito funções nossas.
 * Os nós nascem espalhados na face inicial do globo para leitura
 * imediata. Ao girar, quem passa para trás continua tocável na
 * borda, sem menu de alternância embaixo.
 */
export const FUNCTIONS: FunctionMeta[] = [
  { id: 'flashcards', label: 'Flashcards', order: 1 },
  { id: 'ler-artigo', label: 'Ler artigo', order: 2 },
  { id: 'questoes', label: 'Questões', order: 3 },
  { id: 'licao', label: 'Lição', order: 4 },
  { id: 'resumo', label: 'Resumo', order: 5 },
  { id: 'lei-seca', label: 'Lei Seca', order: 6 },
  { id: 'mapa', label: 'Mapa', order: 7 },
  { id: 'chat', label: 'Chat', order: 8 },
]

export const MARKERS: MarkerDef[] = [
  { id: 'flashcards', label: 'Flashcards', lat: 38, lon: -128 },
  { id: 'ler-artigo', label: 'Ler artigo', lat: 50, lon: -75 },
  { id: 'questoes', label: 'Questões', lat: 38, lon: -22 },
  { id: 'licao', label: 'Lição', lat: 8, lon: -10 },
  { id: 'resumo', label: 'Resumo', lat: -28, lon: -28 },
  { id: 'lei-seca', label: 'Lei Seca', lat: -40, lon: -75 },
  { id: 'mapa', label: 'Mapa', lat: -28, lon: -122 },
  { id: 'chat', label: 'Chat', lat: 8, lon: -140 },
]
