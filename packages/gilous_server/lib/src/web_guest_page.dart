/// Page web HTTP autonome servie par l'hote Wi-Fi local (Section 8.B).
/// Permet a un invite sur navigateur (Chrome/Safari) de jouer sans mixed-content HTTPS->WS.
String buildWebGuestHtml({String? defaultRoomCode}) {
  final safeCode = (defaultRoomCode ?? '').replaceAll(RegExp('[^A-Z0-9]'), '');
  return '''<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width,initial-scale=1" />
  <title>A à Z Gilous — Invité Wi-Fi local</title>
  <link href="https://fonts.googleapis.com/css2?family=Poppins:wght@600;700&family=Nunito:wght@400;700;800&display=swap" rel="stylesheet" />
  <style>
    :root {
      --bg: #14183D;
      --surface: #1E2456;
      --card: #272E6B;
      --cream: #FFF6DF;
      --cream-border: #E4D2A7;
      --lemon: #F7E03C;
      --red: #FF4D5A;
      --green: #38D399;
      --txt: #F6F7FB;
      --muted: #B3B9DC;
      --border: rgba(255,255,255,0.08);
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      font-family: 'Nunito', system-ui, -apple-system, sans-serif;
      background: var(--bg);
      color: var(--txt);
      min-height: 100vh;
      display: flex;
      justify-content: center;
      align-items: flex-start;
      padding: 16px;
    }
    .app { width: 100%; max-width: 560px; }
    h1 {
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      color: var(--lemon);
      text-align: center;
      margin: 16px 0 24px;
      font-size: 28px;
      letter-spacing: 0.5px;
    }
    .card {
      background: var(--card);
      border: 1px solid var(--border);
      border-radius: 18px;
      padding: 20px;
      margin-bottom: 16px;
      box-shadow: 0 4px 20px rgba(0,0,0,0.25);
    }
    .header-card {
      background: var(--surface);
      border-radius: 16px;
      padding: 14px 20px;
      margin-bottom: 16px;
      display: flex;
      flex-direction: column;
      gap: 8px;
    }
    .score-row {
      display: flex;
      justify-content: space-between;
      align-items: center;
      font-size: 16px;
    }
    .score-label { color: var(--muted); font-size: 13px; text-transform: uppercase; letter-spacing: 1px; }
    .player-chip {
      display: flex;
      align-items: center;
      gap: 8px;
      font-weight: 700;
    }
    .score-num {
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      font-size: 22px;
      color: var(--lemon);
    }
    .vs {
      color: var(--muted);
      font-weight: 800;
      font-size: 14px;
    }
    label {
      display: block;
      font-family: 'Poppins', sans-serif;
      font-weight: 600;
      font-size: 14px;
      margin-bottom: 6px;
      color: var(--muted);
    }
    input {
      width: 100%;
      font-family: 'Nunito', sans-serif;
      font-size: 16px;
      font-weight: 700;
      border-radius: 12px;
      border: 2px solid transparent;
      padding: 12px 16px;
      margin-bottom: 14px;
      background: var(--surface);
      color: var(--txt);
      outline: none;
      transition: border-color 0.2s;
    }
    input:focus { border-color: var(--lemon); }
    input::placeholder { color: var(--muted); }
    button {
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      font-size: 16px;
      border-radius: 14px;
      border: none;
      padding: 14px 24px;
      cursor: pointer;
      transition: transform 0.1s, opacity 0.2s;
    }
    button:active { transform: scale(0.97); }
    button.primary {
      background: var(--lemon);
      color: var(--bg);
      width: 100%;
      margin-top: 4px;
    }
    button.secondary {
      background: transparent;
      color: var(--lemon);
      border: 2px solid var(--lemon);
    }
    button.tile {
      background: var(--cream);
      color: var(--bg);
      min-width: 52px;
      min-height: 56px;
      padding: 8px 4px;
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      font-size: 22px;
      border: 2px solid var(--cream-border);
      border-radius: 12px;
      box-shadow: 0 2px 0 var(--cream-border);
    }
    button.tile.used { opacity: 0.3; pointer-events: none; }
    button.tile:disabled { opacity: 0.4; }
    .tiles {
      display: flex;
      flex-wrap: wrap;
      justify-content: center;
      gap: 8px;
      margin: 20px 0;
    }
    .tile-display {
      background: var(--cream);
      color: var(--bg);
      min-width: 44px;
      min-height: 48px;
      display: flex;
      align-items: center;
      justify-content: center;
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      font-size: 20px;
      border: 2px solid var(--cream-border);
      border-radius: 10px;
      box-shadow: 0 2px 0 var(--cream-border);
    }
    .muted { color: var(--muted); font-size: 14px; }
    .hint {
      text-align: center;
      color: var(--muted);
      font-size: 14px;
      margin: 8px 0 16px;
    }
    .word-zone {
      background: var(--surface);
      border: 2px solid rgba(255,255,255,0.12);
      border-radius: 16px;
      padding: 16px;
      min-height: 72px;
      display: flex;
      align-items: center;
      justify-content: center;
      margin: 16px 0;
      text-align: center;
    }
    .word-zone .placeholder { color: var(--muted); font-size: 14px; }
    .word-zone .word {
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      font-size: 24px;
      color: var(--lemon);
      letter-spacing: 3px;
    }
    .err { color: var(--red); font-weight: 700; text-align: center; margin-top: 10px; }
    .result-title {
      font-family: 'Poppins', sans-serif;
      font-weight: 700;
      font-size: 24px;
      text-align: center;
      margin: 16px 0;
      color: var(--lemon);
    }
    .player-result {
      background: var(--surface);
      border-radius: 12px;
      padding: 12px 16px;
      margin-bottom: 10px;
      display: flex;
      justify-content: space-between;
      align-items: center;
    }
    .player-result .name { font-weight: 700; }
    .player-result .word { color: var(--muted); font-size: 14px; }
    .player-result .pts { font-family: 'Poppins', sans-serif; font-weight: 700; color: var(--lemon); }
    .waiting-msg {
      text-align: center;
      padding: 32px 16px;
      color: var(--muted);
      font-size: 16px;
    }
    .spinner {
      width: 36px;
      height: 36px;
      border: 4px solid var(--border);
      border-top-color: var(--lemon);
      border-radius: 50%;
      animation: spin 1s linear infinite;
      margin: 0 auto 16px;
    }
    @keyframes spin { to { transform: rotate(360deg); } }
  </style>
</head>
<body>
  <div class="app">
    <h1>A à Z Gilous</h1>
    <div id="joinBox" class="card">
      <label>Pseudonyme</label>
      <input id="pseudo" value="Invité Web" maxlength="20" placeholder="Votre nom" />
      <label>Code de salle</label>
      <input id="code" value="$safeCode" maxlength="6" style="text-transform:uppercase" placeholder="XXXXXX" />
      <button class="primary" onclick="joinRoom()">Rejoindre la partie</button>
      <div id="joinErr" class="err"></div>
      <p class="muted" style="text-align:center; margin-top:16px; font-size:13px;">
        Même réseau Wi-Fi requis.<br/>
        L'hôte doit avoir créé une salle et partagé le code.
      </p>
    </div>
    <div id="gameBox" class="card" style="display:none"></div>
  </div>
<script>
let ws, myId, roomCode, seq=1, wordIndices=[], lastLetters=[];
const qs = new URLSearchParams(location.search);
const initialCode = qs.get('c') || qs.get('join');
if (initialCode) document.getElementById('code').value = initialCode.toUpperCase();

const CATEGORY_FR = { consonant: 'consonne', vowel: 'voyelle' };

function joinRoom() {
  const pseudo = document.getElementById('pseudo').value.trim() || 'Invité Web';
  roomCode = document.getElementById('code').value.trim().toUpperCase();
  if (!roomCode) {
    document.getElementById('joinErr').textContent = 'Veuillez entrer le code de salle.';
    return;
  }
  const proto = location.protocol === 'https:' ? 'wss://' : 'ws://';
  ws = new WebSocket(proto + location.host + '/ws');
  ws.onopen = () => ws.send(JSON.stringify({type:'join', matchId:roomCode, seq:seq++, payload:{action:'join', pseudo, avatarId:2}}));
  ws.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.type === 'error') {
      document.getElementById('joinErr').textContent = msg.payload.message || 'Erreur';
      return;
    }
    if (msg.type === 'tiebreak_attempt') {
      const p = msg.payload || {};
      window._tbFeedback = p.accepted ? (p.valid ? 'Mot valide !' : (p.message || 'Tentative enregistrée.')) : (p.message || 'Tentative refusée.');
      if (window._lastS) render(window._lastS);
      return;
    }
    if (msg.type === 'event') {
      const p = msg.payload || {};
      if (p.message) window._tbFeedback = p.message;
      if (window._lastS) render(window._lastS);
      return;
    }
    if (msg.type === 'snapshot') {
      myId = msg.playerId || myId;
      document.getElementById('joinBox').style.display = 'none';
      const gb = document.getElementById('gameBox');
      gb.style.display = 'block';
      render(msg.payload.snapshot);
    }
  };
  setInterval(() => {
    if (ws && ws.readyState === 1 && roomCode) ws.send(JSON.stringify({type:'ping', matchId:roomCode, seq:seq++, playerId:myId}));
  }, 5000);
}

function send(type, payload={}) {
  ws.send(JSON.stringify({type, matchId:roomCode, seq:seq++, playerId:myId, payload}));
}

function scoreHeader(s) {
  const p1 = s.players[0], p2 = s.players[1];
  if (!p2) return `<div class="header-card"><div class="hint">En attente d'un adversaire...</div></div>`;
  const s1 = s.totalScores[p1.id] || 0;
  const s2 = s.totalScores[p2.id] || 0;
  return `<div class="header-card">
    <div class="score-row">
      <span class="player-chip">⭐ <span>\${p1.pseudo}</span></span>
      <span class="score-num">\${s1}</span>
    </div>
    <div class="score-row">
      <span class="vs">VS</span>
    </div>
    <div class="score-row">
      <span class="player-chip">⚡ <span>\${p2.pseudo}</span></span>
      <span class="score-num">\${s2}</span>
    </div>
  </div>`;
}

function render(s) {
  const gb = document.getElementById('gameBox');
  const header = scoreHeader(s);
  if (s.status === 'finished' || s.status === 'forfeited') {
    const winner = s.winnerId ? s.players.find(p => p.id === s.winnerId) : null;
    const w = winner ? `\${winner.pseudo} gagne !` : 'Match nul !';
    gb.innerHTML = header + `<div class="result-title">\${w}</div><button class="primary" onclick="location.reload()">Retour à l'accueil</button>`;
    return;
  }
  if (s.status === 'tiebreak' && s.tiebreak && s.tiebreak.currentTrial) {
    const t = s.tiebreak.currentTrial;
    const letters = (t.letters || []).map(c => `<span class="tile-display">\${c}</span>`).join('');
    const prev = (s.tiebreak.trials || []).filter(x => x.endedAt && x.targetWord && x.number !== t.number)
      .map(x => `<div class="hint">Épreuve \${x.number} : solution \${String(x.targetWord).toUpperCase()}</div>`).join('');
    const fb = window._tbFeedback ? `<p class="hint" style="color:var(--lemon);">\${window._tbFeedback}</p>` : '';
    gb.innerHTML = header + `<div class="result-title">Départage — Épreuve \${t.number}</div><div class="tiles">\${letters}</div>` + prev + fb +
      `<div style="display:flex; gap:12px; justify-content:center; margin-top:12px;">
         <input id="tbWord" maxlength="9" placeholder="Votre mot" style="text-transform:uppercase;" />
         <button class="primary" style="width:auto;" onclick="submitTiebreak()">Valider</button>
       </div>
       <p class="hint">Trouvez le mot de 9 lettres (épreuve 3 : le mot le plus long).</p>`;
    window._lastS = s;
    return;
  }
  const r = s.currentRound;
  if (!r) { gb.innerHTML = header + `<div class="waiting-msg"><div class="spinner"></div>En attente...</div>`; return; }
  const tilesDisplay = r.picks.map(p => `<span class="tile-display">\${p.letter}</span>`).join('');
  if (r.phase === 'announcing') {
    const myTurn = r.currentAnnouncerId === myId;
    gb.innerHTML = header + `<div class="tiles">\${tilesDisplay}</div>` + (myTurn
      ? `<p class="hint" style="color:var(--lemon); font-weight:700;">À vous d'annoncer !</p>
         <div style="display:flex; gap:12px; justify-content:center;">
           <button class="secondary" onclick="send('announce',{category:'consonant'})">Consonne</button>
           <button class="secondary" onclick="send('announce',{category:'vowel'})">Voyelle</button>
         </div>`
      : `<div class="waiting-msg"><div class="spinner"></div>L'adversaire annonce la catégorie...</div>`);
  } else if (r.phase === 'picking') {
    const myTurn = r.currentChooserId === myId;
    const catFr = CATEGORY_FR[r.currentCategory] || r.currentCategory;
    const kb = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('').map(c => `<button class="tile" onclick="send('pick',{letter:'\${c}'})">\${c}</button>`).join('');
    gb.innerHTML = header + `<div class="tiles">\${tilesDisplay}</div>` + (myTurn
      ? `<p class="hint">Choisissez une <b style="color:var(--lemon);">\${catFr}</b></p><div class="tiles">\${kb}</div>`
      : `<div class="waiting-msg"><div class="spinner"></div>L'adversaire choisit une \${catFr}...</div>`);
  } else if (r.phase === 'searching') {
    if (r.submissionsByPlayer && r.submissionsByPlayer[myId]) {
      gb.innerHTML = header + `<div class="tiles">\${tilesDisplay}</div><div class="waiting-msg"><div class="spinner"></div>Mot envoyé ! En attente de l'adversaire...</div>`;
      return;
    }
    lastLetters = r.picks.map(p => p.letter);
    const revealMs = r.phaseStartedAt ? (new Date(r.phaseStartedAt).getTime() - Date.now()) : 0;
    if (revealMs > 0) {
      const big = lastLetters.map(c => `<span class="tile-display" style="font-size:28px;">\${c}</span>`).join('');
      gb.innerHTML = header + `<div class="result-title">Mémorisez les lettres !</div><div class="tiles">\${big}</div><div class="waiting-msg">La recherche commence dans \${Math.ceil(revealMs / 1000)} s...</div>`;
      window._lastS = s;
      setTimeout(() => { if (window._lastS === s) render(s); }, revealMs + 150);
      return;
    }
    const pool = lastLetters.map((c,i) => `<button class="tile \${wordIndices.includes(i)?'used':''}" onclick="toggleTile(\${i})">\${c}</button>`).join('');
    const word = wordIndices.map(i => lastLetters[i]).join('');
    const wordZone = word
      ? `<div class="word-zone"><span class="word">\${word}</span></div>`
      : `<div class="word-zone"><span class="placeholder">Touchez les tuiles pour composer votre mot</span></div>`;
    gb.innerHTML = header + wordZone + `<div class="tiles">\${pool}</div>
      <div style="display:flex; gap:12px; justify-content:center; margin-top:8px;">
        <button class="secondary" onclick="wordIndices=[];render(window._lastS)">Effacer</button>
        <button class="primary" style="width:auto;" onclick="send('submit',{word:'\${word}'});wordIndices=[];" \${word?'':'disabled'}>Valider</button>
      </div>`;
    window._lastS = s;
  } else if (r.phase === 'roundSummary') {
    const results = s.players.map(p => {
      const sub = r.submissionsByPlayer[p.id];
      const word = (sub && sub.rawWord) || '—';
      const pts = (sub && sub.valid) ? '+'+sub.points : 0;
      return `<div class="player-result"><div><div class="name">\${p.pseudo}</div><div class="word">\${word}</div></div><div class="pts">\${pts} pts</div></div>`;
    }).join('');
    gb.innerHTML = header + `<div class="tiles">\${tilesDisplay}</div><div class="result-title">Fin de la manche</div>` + results + `<button class="primary" onclick="send('ready',{})" style="margin-top:16px;">Continuer</button>`;
  }
}
function submitTiebreak() {
  const el = document.getElementById('tbWord');
  const w = el ? el.value.trim().toUpperCase() : '';
  if (!w) return;
  window._tbFeedback = '';
  send('submit', {word: w});
}
function toggleTile(i) {
  if (!wordIndices.includes(i)) { wordIndices.push(i); render(window._lastS); }
}
</script>
</body>
</html>''';
}
