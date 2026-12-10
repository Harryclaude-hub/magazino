import { useId } from 'react'
import './kopf-streifen.css'

/* Duenner Streifen ganz oben in der Kopfzeile (E114): blaue Linie mit einem
 * Schild, darauf "magazino" in kursiver, zweifarbig blauer Schrift und ein
 * graues Band mit der Flagge Oesterreichs. Nur nach der Anmeldung sichtbar,
 * weil nur angemeldete Seiten die Kopfzeile haben.
 *
 * Reine Optik. Loescht man diese Datei, kopf-streifen.css und die eine Zeile
 * <KopfStreifen /> in AppShell.tsx, ist die Kopfzeile wie vorher.
 *
 * Am Handy beginnt der Streifen mit 10 px freier Flaeche in Kopfzeilenfarbe:
 * iOS 26 faerbt die Statusleiste nach der obersten Kante der Kopfzeile ein,
 * und dort darf nichts liegen, was es verwischen koennte (E113). */

/* Die Buchstaben als Linienzug, gerade gezeichnet und per Schraegung kursiv. */
const WORT = 'M6,60V36A10,10 0 0 1 26,36V60M26,36A10,10 0 0 1 46,36V60M92,43A15,17 0 1 0 62,43A15,17 0 1 0 92,43M92,26V60M138,43A15,17 0 1 0 108,43A15,17 0 1 0 138,43M138,26V68Q138,80 124,80Q115,80 110,75M184,43A15,17 0 1 0 154,43A15,17 0 1 0 184,43M184,26V60M200,26H226L200,60H226M242,27V60M258,60V36A10,10 0 0 1 278,36V60M309,26A15,17 0 1 0 309,60A15,17 0 1 0 309,26'

export function KopfStreifen() {
  return (
    <div className="kopf-streifen" aria-hidden="true">
      <span className="kopf-streifen-linie" />
      <span className="kopf-streifen-schild">
        <StreifenMarke />
      </span>
      <span className="kopf-streifen-linie" />
    </div>
  )
}

function StreifenMarke() {
  const id = useId()
  const blau = `${id}-blau`
  const flagge = `${id}-flagge`
  return (
    <svg viewBox="0 0 410 92" width={76} height={17} focusable="false">
      <defs>
        <linearGradient id={blau} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stopColor="#3f86c0" />
          <stop offset="1" stopColor="#0a4f80" />
        </linearGradient>
        <clipPath id={flagge}>
          <rect x="340" y="35" width="42" height="24" rx="4" />
        </clipPath>
      </defs>
      <g transform="translate(18 0) skewX(-12)">
        <rect x="234" y="30" width="158" height="33" rx="9" fill="#c6c6c8" />
        <g clipPath={`url(#${flagge})`}>
          <rect x="340" y="35" width="42" height="8" fill="#c8102e" />
          <rect x="340" y="43" width="42" height="8" fill="#ffffff" />
          <rect x="340" y="51" width="42" height="8" fill="#c8102e" />
        </g>
        <g fill="none" strokeWidth="11" strokeLinecap="round" strokeLinejoin="round">
          <path transform="translate(3.5 3)" stroke="#abd2ea" d={WORT} />
          <path stroke={`url(#${blau})`} d={WORT} />
        </g>
        <circle cx="245.5" cy="16" r="6.5" fill="#abd2ea" />
        <circle cx="242" cy="13" r="6.5" fill="#3f86c0" />
      </g>
    </svg>
  )
}
