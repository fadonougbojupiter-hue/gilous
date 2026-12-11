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
  <style>
    :root { --bg:#14183D; --card:#272E6B; --cream:#FFF6DF; --lemon:#F7E03C; --red:#FF4D5A; --green:#38D399; --txt:#F6F7FB; }
    body { margin:0; font-family:system-ui,-apple-system,sans-serif; background:var(--bg); color:var(--txt); display:flex; justify-content:center; padding:16px; }
    .app { width:100%; max-width:560px; }
    .card { background:var(--card); border-radius:16px; padding:16px; margin-bottom:12px; }
    h1 { color:var(--lemon); text-align:center; margin:8px 0 16px; }
    input, button { font-size:16px; border-radius:10px; border:none; padding:10px 14px; }
    input { width:100%; box-sizing:border-box; margin:6px 0 10px; background:#1E2456; color:var(--txt); }
    button { background:var(--lemon); color:var(--bg); font-weight:700; cursor:pointer; margin:4px; }
    button.tile { background:var(--cream); color:var(--bg); min-width:44px; min-height:48px; font-size:20px; }
    button.tile.used { opacity:.35; }
    .tiles { display:flex; flex-wrap:wrap; justify-content:center; gap:6px; margin:12px 0; }
    .muted { color:#B3B9DC; font-size:13px; }
    .err { color:var(--red); font-weight:700; }
  </style>
</head>
<body>
  <div class="app">
    <h1>A à Z Gilous</h1>
    <div id="joinBox" class="card">
      <label>Pseudonyme</label>
      <input id="pseudo" value="Invité Web" maxlength="20" />
      <label>Code de salle</label>
      <input id="code" value="$safeCode" maxlength="6" style="text-transform:uppercase" />
      <button onclick="joinRoom()">Rejoindre la partie</button>
      <div id="joinErr" class="err"></div>
    </div>
    <div id="gameBox" class="card" style="display:none"></div>
  </div>
<script>
let ws, myId, roomCode, seq=1, wordIndices=[], lastLetters=[];
const qs = new URLSearchParams(location.search);
const initialCode = qs.get('c') || qs.get('join');
if (initialCode) document.getElementById('code').value = initialCode.toUpperCase();

function joinRoom() {
  const pseudo = document.getElementById('pseudo').value.trim() || 'Invité Web';
  roomCode = document.getElementById('code').value.trim().toUpperCase();
  const proto = location.protocol === 'https:' ? 'wss://' : 'ws://';
  ws = new WebSocket(proto + location.host + '/ws');
  ws.onopen = () => ws.send(JSON.stringify({type:'join', matchId:roomCode, seq:seq++, payload:{action:'join', pseudo, avatarId:2}}));
  ws.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.type === 'error') {
      document.getElementById('joinErr').textContent = msg.payload.message || 'Erreur';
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

function render(s) {
  const gb = document.getElementById('gameBox');
  const p1 = s.players[0], p2 = s.players[1];
  const scoreHtml = p2 ? `<p><b>\${p1.pseudo}</b> \${s.totalScores[p1.id]||0} — \${s.totalScores[p2.id]||0} <b>\${p2.pseudo}</b></p>` : '<p>En attente de joueurs...</p>';
  if (s.status === 'finished' || s.status === 'forfeited') {
    const w = s.winnerId ? s.players.find(p => p.id === s.winnerId).pseudo + ' gagne !' : 'Match nul !';
    gb.innerHTML = scoreHtml + `<h2>\${w}</h2><button onclick="location.reload()">Accueil</button>`;
    return;
  }
  const r = s.currentRound;
  if (!r) { gb.innerHTML = scoreHtml; return; }
  const tiles = r.picks.map(p => `<button class="tile">\${p.letter}</button>`).join('');
  if (r.phase === 'announcing') {
    const myTurn = r.currentAnnouncerId === myId;
    gb.innerHTML = scoreHtml + `<div class="tiles">\${tiles}</div>` + (myTurn
      ? `<button onclick="send('announce',{category:'consonant'})">Consonne</button><button onclick="send('announce',{category:'vowel'})">Voyelle</button>`
      : `<p class="muted">L'adversaire annonce...</p>`);
  } else if (r.phase === 'picking') {
    const myTurn = r.currentChooserId === myId;
    const kb = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.split('').map(c => `<button class="tile" onclick="send('pick',{letter:'\${c}'})">\${c}</button>`).join('');
    gb.innerHTML = scoreHtml + `<div class="tiles">\${tiles}</div>` + (myTurn ? `<p>Choisissez : \${r.currentCategory}</p><div class="tiles">\${kb}</div>` : `<p class="muted">L'adversaire choisit une lettre...</p>`);
  } else if (r.phase === 'searching') {
    if (r.submissionsByPlayer && r.submissionsByPlayer[myId]) {
      gb.innerHTML = scoreHtml + `<div class="tiles">\${tiles}</div><p>Mot envoyé ! En attente de l'adversaire...</p>`;
      return;
    }
    lastLetters = r.picks.map(p => p.letter);
    const pool = lastLetters.map((c,i) => `<button class="tile \${wordIndices.includes(i)?'used':''}" onclick="toggleTile(\${i})">\${c}</button>`).join('');
    const word = wordIndices.map(i => lastLetters[i]).join('');
    gb.innerHTML = scoreHtml + `<p>Mot : <b>\${word || '—'}</b></p><div class="tiles">\${pool}</div><button onclick="wordIndices=[];render(window._lastS)">Effacer</button><button onclick="send('submit',{word:'\${word}'});wordIndices=[];">Valider</button>`;
    window._lastS = s;
  } else if (r.phase === 'roundSummary') {
    const lines = s.players.map(p => {
      const sub = r.submissionsByPlayer[p.id];
      return `<p>\${p.pseudo} : \${(sub && sub.rawWord) || '—'} (\${sub && sub.valid ? '+'+sub.points : 0} pts)</p>`;
    }).join('');
    gb.innerHTML = scoreHtml + lines + `<button onclick="send('ready',{})">Continuer</button>`;
  }
}
function toggleTile(i) {
  if (!wordIndices.includes(i)) { wordIndices.push(i); render(window._lastS); }
}
</script>
</body>
</html>''';
}
