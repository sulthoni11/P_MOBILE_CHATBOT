<?php
// =================================================================
// HANDLER PROXY AJAX (Menghubungkan UI ke index.php dengan aman)
// =================================================================
if (isset($_GET['ajax_query'])) {
    header('Content-Type: application/json; charset=utf-8');
    
    $userInput = trim($_GET['ajax_query']);
    $apiKey    = "qna-st407"; // API Key aman tersimpan di server PHP
    
    // Deteksi otomatis URL folder saat ini agar langsung mengarah ke index.php
    $protocol = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? "https" : "http";
    $host     = $_SERVER['HTTP_HOST'];
    $dir      = rtrim(dirname($_SERVER['PHP_SELF']), '/\\');
    $apiUrl   = "{$protocol}://{$host}{$dir}/index.php?key=" . urlencode($apiKey) . "&input=" . urlencode($userInput);

    $ch = curl_init($apiUrl);
    curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
    curl_setopt($ch, CURLOPT_TIMEOUT, 10);
    $response = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    http_response_code($httpCode ?: 500);
    echo $response ?: json_encode([
        "timestamp" => date("Y-m-d H:i:s"),
        "message"   => "Connection Error",
        "input"     => $userInput,
        "response"  => "Gagal terhubung ke index.php"
    ]);
    exit;
}
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>QNA Oracle — Smart Interface</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <style>
    @keyframes popIn {
      0% { opacity: 0; transform: scale(0.96) translateY(10px); }
      100% { opacity: 1; transform: scale(1) translateY(0); }
    }
    .animate-pop { animation: popIn 0.35s cubic-bezier(0.16, 1, 0.3, 1) forwards; }
    .bg-grid {
      background-size: 32px 32px;
      background-image: radial-gradient(circle, rgba(255, 255, 255, 0.06) 1px, transparent 1px);
    }
  </style>
</head>
<body class="bg-slate-950 bg-grid text-slate-100 min-h-screen flex flex-col items-center justify-center p-4 sm:p-6 font-sans selection:bg-indigo-500 selection:text-white">

  <div class="w-full max-w-2xl space-y-6">
    
    <!-- Header Minimalis -->
    <div class="text-center space-y-1">
      <div class="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-indigo-500/10 border border-indigo-500/20 text-indigo-400 text-xs font-mono tracking-wider uppercase">
        <span class="w-1.5 h-1.5 rounded-full bg-indigo-400 animate-ping"></span>
        Knowledge Engine Ready
      </div>
      <h1 class="text-2xl sm:text-3xl font-bold tracking-tight text-white">Tanyakan Apa Saja</h1>
    </div>

    <!-- Spotlight Command Input -->
    <form id="queryForm" class="relative group">
      <div class="absolute -inset-1 bg-gradient-to-r from-indigo-500 via-purple-500 to-pink-500 rounded-2xl blur opacity-25 group-hover:opacity-50 transition duration-300"></div>
      <div class="relative flex items-center bg-slate-900/95 border border-slate-700/80 rounded-2xl p-2 shadow-2xl backdrop-blur-xl">
        <span class="pl-4 pr-2 text-indigo-400 font-mono text-lg select-none">&gt;</span>
        <input 
          type="text" 
          id="inputField" 
          placeholder="Ketik pertanyaan Anda di sini..." 
          class="w-full bg-transparent py-3 px-2 text-slate-100 placeholder-slate-500 focus:outline-none text-base sm:text-lg"
          required
          autocomplete="off"
        />
        <button 
          type="submit" 
          id="submitBtn"
          class="bg-indigo-600 hover:bg-indigo-500 active:scale-95 text-white font-medium px-5 py-3 rounded-xl transition-all cursor-pointer shrink-0 flex items-center gap-2 shadow-lg shadow-indigo-600/20">
          <span>Tanya</span>
          <kbd class="hidden sm:inline-block text-[10px] bg-indigo-700/80 px-1.5 py-0.5 rounded text-indigo-200 font-mono">ENTER</kbd>
        </button>
      </div>
    </form>

    <!-- Kartu Hasil Utama (Bukan Chat Bubble) -->
    <div id="resultContainer" class="hidden">
      <div id="resultCard" class="bg-slate-900/90 border border-slate-800 rounded-3xl p-6 sm:p-8 shadow-2xl backdrop-blur-md relative overflow-hidden">
        
        <!-- Efek Cahaya Dekoratif -->
        <div id="glowAccent" class="absolute -top-24 -right-24 w-48 h-48 bg-emerald-500/10 rounded-full blur-3xl pointer-events-none"></div>

        <!-- Baris Metadata JSON (Status & Timestamp) -->
        <div class="flex flex-wrap items-center justify-between gap-2 text-xs text-slate-400 mb-6 pb-4 border-b border-slate-800/80">
          <div class="flex items-center gap-2">
            <span id="statusDot" class="w-2.5 h-2.5 rounded-full bg-emerald-400"></span>
            <span id="statusText" class="font-mono font-semibold tracking-wider text-emerald-400">OK</span>
          </div>
          <div class="flex items-center gap-3 font-mono text-slate-500">
            <span id="timestampText">2026-12-02 02:19:33</span>
            <button onclick="copyResponse()" title="Salin Jawaban" class="hover:text-slate-200 transition cursor-pointer">
              📋 Salin
            </button>
          </div>
        </div>

        <!-- Konteks Input -->
        <div class="mb-5">
          <span class="text-[11px] font-mono uppercase tracking-widest text-slate-500 block mb-1">Input Query</span>
          <p id="echoInput" class="text-slate-300 text-base sm:text-lg font-medium"></p>
        </div>

        <!-- Sorotan Response Utama -->
        <div class="bg-slate-950/70 border border-slate-800/90 rounded-2xl p-5 sm:p-6">
          <span class="text-[11px] font-mono uppercase tracking-widest text-indigo-400 block mb-2">Response Output</span>
          <p id="responseOutput" class="text-2xl sm:text-4xl font-extrabold text-transparent bg-clip-text bg-gradient-to-r from-white via-slate-100 to-slate-300 leading-tight"></p>
        </div>
      </div>
    </div>

    <!-- Jejak Pertanyaan Sesi Ini (Chips Interaktif) -->
    <div id="historySection" class="hidden pt-2">
      <p class="text-xs font-mono text-slate-500 mb-2.5 uppercase tracking-wider">Riwayat Sesi Ini (Klik untuk ulangi):</p>
      <div id="historyChips" class="flex flex-wrap gap-2"></div>
    </div>

  </div>

  <script>
    const form = document.getElementById('queryForm');
    const inputField = document.getElementById('inputField');
    const submitBtn = document.getElementById('submitBtn');
    const resultContainer = document.getElementById('resultContainer');
    const resultCard = document.getElementById('resultCard');
    const historySection = document.getElementById('historySection');
    const historyChips = document.getElementById('historyChips');
    
    let sessionHistory = [];

    form.addEventListener('submit', async (e) => {
      e.preventDefault();
      const query = inputField.value.trim();
      if (!query) return;

      // State Loading
      submitBtn.disabled = true;
      submitBtn.innerHTML = `<span class="animate-spin inline-block w-4 h-4 border-2 border-white border-t-transparent rounded-full"></span>`;

      try {
        // Memanggil handler PHP di file yang sama (ui.php?ajax_query=...)
        const res = await fetch(`?ajax_query=${encodeURIComponent(query)}`);
        const data = await res.json();

        renderResult(data, res.ok);
        if (res.ok && data.input) {
          addToHistory(data.input);
        }
      } catch (err) {
        renderResult({
          timestamp: new Date().toISOString().replace('T', ' ').substring(0, 19),
          message: "NETWORK ERROR",
          input: query,
          response: "Terjadi kesalahan jaringan."
        }, false);
      } finally {
        submitBtn.disabled = false;
        submitBtn.innerHTML = `<span>Tanya</span><kbd class="hidden sm:inline-block text-[10px] bg-indigo-700/80 px-1.5 py-0.5 rounded text-indigo-200 font-mono">ENTER</kbd>`;
      }
    });

    function renderResult(data, isSuccess) {
      resultContainer.classList.remove('hidden');
      
      // Reset animasi kartu
      resultCard.classList.remove('animate-pop');
      void resultCard.offsetWidth;
      resultCard.classList.add('animate-pop');

      const isOk = isSuccess && data.message === "OK";
      
      // Update warna status (Hijau jika OK, Merah jika error API key / parameter)
      document.getElementById('statusDot').className = `w-2.5 h-2.5 rounded-full ${isOk ? 'bg-emerald-400 animate-pulse' : 'bg-rose-500'}`;
      document.getElementById('statusText').className = `font-mono font-semibold tracking-wider ${isOk ? 'text-emerald-400' : 'text-rose-400'}`;
      document.getElementById('glowAccent').className = `absolute -top-24 -right-24 w-48 h-48 rounded-full blur-3xl pointer-events-none ${isOk ? 'bg-emerald-500/10' : 'bg-rose-500/10'}`;

      document.getElementById('statusText').textContent = `STATUS: ${data.message}`;
      document.getElementById('timestampText').textContent = data.timestamp;
      document.getElementById('echoInput').textContent = `"${data.input ?? inputField.value}"`;
      
      // Efek ketikan cepat untuk response
      const outEl = document.getElementById('responseOutput');
      const fullText = data.response ?? "Tidak ada jawaban ditemukan.";
      outEl.textContent = "";
      let i = 0;
      const typer = setInterval(() => {
        outEl.textContent += fullText.charAt(i);
        i++;
        if (i >= fullText.length) clearInterval(typer);
      }, 18);
    }

    function addToHistory(text) {
      if (!sessionHistory.includes(text)) {
        sessionHistory.unshift(text);
        if (sessionHistory.length > 5) sessionHistory.pop();
        
        historySection.classList.remove('hidden');
        historyChips.innerHTML = sessionHistory.map(item => `
          <button 
            type="button"
            onclick="reRunQuery('${item.replace(/'/g, "\\'")}')"
            class="text-xs bg-slate-900 hover:bg-slate-800 text-slate-300 border border-slate-800 px-3 py-1.5 rounded-full transition cursor-pointer">
            ${item}
          </button>
        `).join('');
      }
    }

    function reRunQuery(text) {
      inputField.value = text;
      form.dispatchEvent(new Event('submit'));
    }

    function copyResponse() {
      const text = document.getElementById('responseOutput').textContent;
      navigator.clipboard.writeText(text);
      alert('Jawaban disalin: ' + text);
    }
  </script>
</body>
</html>