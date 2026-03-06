<%@ Page Language="C#" AutoEventWireup="true" CodeBehind="Default.aspx.cs" Inherits="DigitalSignatureSystem.Default" %>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>Digital Signature System</title>
    <script src="https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.min.js"></script>
    <style>
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body { font-family: 'Segoe UI', Tahoma, sans-serif; background: #f0f2f5; color: #333; }

        .header {
            background: linear-gradient(135deg, #1a237e, #283593);
            color: #fff; padding: 16px 28px;
            display: flex; align-items: center; gap: 12px;
            box-shadow: 0 2px 8px rgba(0,0,0,0.3);
        }
        .header h1 { font-size: 1.4rem; }

        .container { max-width: 1500px; margin: 0 auto; padding: 18px; }
        .card {
            background: #fff; border-radius: 10px; padding: 18px;
            margin-bottom: 16px; box-shadow: 0 2px 10px rgba(0,0,0,0.08);
        }
        .card h2 {
            color: #1a237e; margin-bottom: 12px; font-size: 0.98rem;
            border-bottom: 2px solid #e8eaf6; padding-bottom: 8px;
        }
        .two-col { display: flex; gap: 18px; }
        .left-panel  { flex: 0 0 310px; }
        .right-panel { flex: 1; min-width: 0; }

        /* Upload */
        .upload-area {
            border: 2px dashed #7986cb; border-radius: 10px;
            padding: 26px; text-align: center; cursor: pointer;
            transition: background 0.2s;
        }
        .upload-area:hover { background: #e8eaf6; }
        #fileUpload { display: none; }

        /* Steps */
        .steps { display: flex; gap: 6px; margin-bottom: 16px; }
        .step { flex:1; text-align:center; padding:9px; background:#e8eaf6; border-radius:8px; font-size:0.8rem; border-bottom:3px solid transparent; }
        .step.active { background:#c5cae9; border-color:#3f51b5; font-weight:bold; color:#1a237e; }
        .step.done   { background:#e8f5e9; border-color:#43a047; color:#2e7d32; }

        /* Page list */
        .page-list { display:flex; flex-wrap:wrap; gap:5px; margin-top:8px; }
        .page-pill {
            padding: 4px 10px; border-radius: 14px; font-size: 0.78rem;
            background: #e8eaf6; border: 2px solid transparent;
            cursor: pointer; transition: all 0.18s; font-weight: 500;
        }
        .page-pill:hover    { border-color: #7986cb; }
        .page-pill.active   { background: #3f51b5; color: #fff; border-color: #3f51b5; }
        .page-pill.signed   { background: #e8f5e9; color: #2e7d32; border-color: #43a047; }
        .page-pill.in-range { background: #fff3e0; color: #e65100; border-color: #fb8c00; }
        .page-pill.disabled { background: #ffebee; color: #c62828; border-color: #e53935; cursor: not-allowed; }
        .page-pill.confirmed{ background: #f3e5f5; color: #6a1b9a; border-color: #8e24aa; cursor: not-allowed; }

        /* ── Range Selector Panel ── */
        #rangePanel {
            display: none;
            background: linear-gradient(135deg, #e3f2fd, #e8eaf6);
            border: 2px solid #1976d2; border-radius: 10px;
            padding: 16px; margin-bottom: 16px;
        }
        #rangePanel h3 { color: #1a237e; font-size: 0.95rem; margin-bottom: 10px; }
        .range-row { display: flex; align-items: center; gap: 10px; flex-wrap: wrap; }
        .range-row label { font-size: 0.85rem; font-weight: bold; color: #555; }
        .range-select {
            padding: 6px 10px; border-radius: 6px; border: 2px solid #90caf9;
            font-size: 0.88rem; background: #fff; color: #1a237e; font-weight: bold;
            cursor: pointer;
        }
        .range-hint {
            font-size: 0.78rem; color: #1976d2; margin-top: 8px;
            background: #fff; padding: 6px 10px; border-radius: 6px;
            border-left: 3px solid #1976d2;
        }
        #applyRangeBtn {
            background: #1976d2; color: #fff; border: none;
            padding: 8px 18px; border-radius: 6px; font-weight: bold;
            cursor: pointer; font-size: 0.88rem;
        }
        #applyRangeBtn:hover { background: #1565c0; }
        #skipRangeBtn {
            background: #fff; color: #555; border: 2px solid #ccc;
            padding: 8px 14px; border-radius: 6px; font-size: 0.85rem;
            cursor: pointer;
        }
        #skipRangeBtn:hover { background: #f5f5f5; }

        /* Vendor */
        .vendor-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 7px; }
        .vendor-btn {
            padding: 9px; border-radius: 8px; border: 2px solid #c5cae9;
            background: #f5f5f5; cursor: pointer; font-weight: bold;
            transition: all 0.2s; font-size: 0.88rem;
        }
        .vendor-btn:hover { background: #e8eaf6; }
        .vendor-btn.v1.active { background:#e53935; color:#fff; border-color:#c62828; }
        .vendor-btn.v2.active { background:#43a047; color:#fff; border-color:#2e7d32; }
        .vendor-btn.v3.active { background:#fb8c00; color:#fff; border-color:#e65100; }
        .vendor-btn.v4.active { background:#8e24aa; color:#fff; border-color:#6a1b9a; }

        /* PDF Canvas */
        #pdfWrapper {
            position: relative; overflow: auto; max-height: 72vh;
            border: 2px solid #c5cae9; border-radius: 8px;
            background: #616161; display: flex;
            justify-content: center; align-items: flex-start;
        }
        #pdfCanvasContainer { position: relative; display: inline-block; }
        #pdfCanvas { display: block; cursor: crosshair; }
        #signatureOverlay {
            position: absolute; top: 0; left: 0;
            width: 100%; height: 100%; pointer-events: none;
        }

        /* Signature markers */
        .sig-marker {
            position: absolute; transform: translate(-50%, -50%);
            background: rgba(255,255,255,0.95); border: 2px solid;
            border-radius: 5px; padding: 3px 8px; font-size: 10px;
            font-weight: bold; white-space: nowrap; pointer-events: auto;
            box-shadow: 0 2px 8px rgba(0,0,0,0.3); z-index: 8;
            cursor: default;
        }
        .sig-marker.v1 { border-color:#e53935; color:#e53935; }
        .sig-marker.v2 { border-color:#43a047; color:#43a047; }
        .sig-marker.v3 { border-color:#fb8c00; color:#fb8c00; }
        .sig-marker.v4 { border-color:#8e24aa; color:#8e24aa; }
        .sig-marker .del-x { margin-left:4px; color:#bbb; cursor:pointer; font-style:normal; }
        .sig-marker .del-x:hover { color:#e53935; }
        .sig-marker.copied { opacity: 0.75; border-style: dashed; }

        /* Page disabled overlay */
        #pageDisabledOverlay {
            position: absolute; top:0; left:0; width:100%; height:100%;
            background: rgba(0,0,0,0.4); display: none;
            align-items: center; justify-content: center; z-index: 20;
        }
        #pageDisabledOverlay .overlay-text {
            background:#fff; padding:14px 26px; border-radius:8px;
            font-size:0.95rem; font-weight:bold; border:2px solid;
        }

        /* Info banner */
        #modeBanner {
            padding: 8px 12px; border-radius: 6px; font-size: 0.84rem;
            font-weight: bold; margin-bottom: 10px; display: none;
            border: 2px solid #1976d2; background: #e3f2fd; color: #1565c0;
        }
        #rangeBanner {
            padding: 8px 12px; border-radius: 6px; font-size: 0.84rem;
            margin-bottom: 10px; display: none;
            border: 2px solid #fb8c00; background: #fff3e0; color: #e65100;
            font-weight: bold;
        }

        /* Table */
        .sig-table { width:100%; border-collapse:collapse; font-size:0.82rem; }
        .sig-table th { background:#3f51b5; color:#fff; padding:8px 9px; text-align:left; }
        .sig-table td { padding:6px 9px; border-bottom:1px solid #eee; }
        .sig-table tr:hover td { background:#f9f9f9; }
        .badge { display:inline-block; padding:2px 7px; border-radius:10px; font-size:0.76rem; font-weight:bold; }
        .badge-v1{background:#ffebee;color:#e53935;}
        .badge-v2{background:#e8f5e9;color:#43a047;}
        .badge-v3{background:#fff3e0;color:#fb8c00;}
        .badge-v4{background:#f3e5f5;color:#8e24aa;}
        .badge-copy{background:#e3f2fd;color:#1565c0;font-size:0.7rem;}
        .badge-orig{background:#e8f5e9;color:#2e7d32;font-size:0.7rem;}

        /* Buttons */
        .btn { padding:8px 18px; border-radius:6px; border:none; cursor:pointer; font-size:0.88rem; font-weight:bold; transition:all 0.2s; }
        .btn-primary{background:#3f51b5;color:#fff;} .btn-primary:hover{background:#303f9f;}
        .btn-success{background:#43a047;color:#fff;} .btn-success:hover{background:#2e7d32;}
        .btn-danger {background:#e53935;color:#fff;} .btn-danger:hover{background:#c62828;}
        .btn:disabled{opacity:.5;cursor:not-allowed;}

        .alert{padding:10px 14px;border-radius:6px;margin-bottom:12px;font-size:0.88rem;}
        .alert-info   {background:#e3f2fd;color:#1565c0;border-left:4px solid #1976d2;}
        .alert-success{background:#e8f5e9;color:#2e7d32;border-left:4px solid #43a047;}
        .alert-error  {background:#ffebee;color:#c62828;border-left:4px solid #e53935;}

        .page-nav{display:flex;align-items:center;gap:9px;margin-bottom:10px;}
        .page-nav .btn{padding:6px 14px;font-size:0.83rem;}

        #loader{display:none;position:fixed;inset:0;background:rgba(255,255,255,.82);z-index:1000;align-items:center;justify-content:center;}
        .spinner{width:44px;height:44px;border:5px solid #c5cae9;border-top-color:#3f51b5;border-radius:50%;animation:spin .8s linear infinite;}
        @keyframes spin{to{transform:rotate(360deg);}}

        .confirmed-banner{background:#e8f5e9;border:2px solid #43a047;border-radius:8px;padding:16px;text-align:center;color:#2e7d32;font-size:1rem;font-weight:bold;}
    </style>
</head>
<body>
<div id="loader"><div class="spinner"></div></div>

<div class="header">
    <span style="font-size:2rem">✍️</span>
    <h1>Digital Signature System</h1>
    <span style="margin-left:auto;font-size:0.78rem;opacity:.85;">
        All Pages = Dynamic | Coordinates = Actual Pixels
    </span>
</div>

<form id="mainForm" runat="server" enctype="multipart/form-data">
    <asp:HiddenField ID="hfDocumentID" runat="server" Value="0" />
    <asp:HiddenField ID="hfPDFName"    runat="server" Value="" />
    <asp:HiddenField ID="hfSavedFile"  runat="server" Value="" />
    <asp:HiddenField ID="hfTotalPages" runat="server" Value="0" />

    <div class="container">

        <div class="steps">
            <div class="step" id="step1">① Upload PDF</div>
            <div class="step" id="step2">② Sign Page 1</div>
            <div class="step" id="step3">③ Select Range &amp; Sign</div>
            <div class="step" id="step4">④ Confirm &amp; Lock</div>
        </div>

        <asp:Panel ID="pnlAlert" runat="server" Visible="false">
            <div class="alert" id="alertBox" runat="server"></div>
        </asp:Panel>

        <!-- ===== UPLOAD ===== -->
        <div class="card" id="uploadSection">
            <h2>📤 Step 1: Upload PDF</h2>
            <div class="upload-area" onclick="document.getElementById('fileUpload').click()">
                <div style="font-size:2.5rem;color:#7986cb">📄</div>
                <p style="color:#555;margin-top:8px;">Click to select a PDF file (max 50 MB)</p>
                <p style="color:#999;font-size:0.8rem;margin-top:4px;">All pages are dynamic — click anywhere to sign</p>
            </div>
            <input type="file" id="fileUpload" name="fileUpload" accept=".pdf" onchange="previewFile(this)" />
            <div id="selFileName" style="margin-top:7px;color:#555;font-size:0.85rem;"></div>
            <div style="margin-top:11px;">
                <asp:Button ID="btnUpload" runat="server" Text="Upload PDF"
                            CssClass="btn btn-primary" OnClick="btnUpload_Click" />
            </div>
        </div>

        <!-- ===== MAIN WORK AREA ===== -->
        <asp:Panel ID="pnlSignature" runat="server" Visible="false">

            <!-- ── Range Selector Panel (shows after page 1 signed) ── -->
            <div id="rangePanel">
                <h3>📋 Page 1 signed! Now select range for remaining pages</h3>
                <p style="font-size:0.82rem;color:#555;margin-bottom:10px;">
                    Sign on any page in the range → same signature auto-copies to all pages in range.
                </p>
                <div class="range-row">
                    <label>From Page:</label>
                    <select id="rangeFrom" class="range-select"></select>
                    <label>To Page:</label>
                    <select id="rangeTo" class="range-select"></select>
                    <button type="button" id="applyRangeBtn" onclick="applyRange()">✅ Apply Range</button>
                    <button type="button" id="skipRangeBtn"  onclick="skipRange()">Skip (sign manually)</button>
                </div>
                <div class="range-hint" id="rangeHint" style="display:none;"></div>
            </div>

            <div class="two-col">
                <!-- LEFT PANEL -->
                <div class="left-panel">

                    <div class="card">
                        <h2>📋 Pages</h2>
                        <div class="page-list" id="pageList"></div>
                        <div style="margin-top:10px;font-size:0.75rem;color:#888;">
                            <span style="background:#3f51b5;color:#fff;padding:1px 6px;border-radius:8px;">Active</span> &nbsp;
                            <span style="background:#fff3e0;color:#e65100;border:1px solid #fb8c00;padding:1px 6px;border-radius:8px;">In Range</span> &nbsp;
                            <span style="background:#e8f5e9;color:#2e7d32;border:1px solid #43a047;padding:1px 6px;border-radius:8px;">Signed</span>
                        </div>
                    </div>

                    <div class="card">
                        <h2>👤 Select Vendor</h2>
                        <div class="vendor-grid">
                            <button type="button" class="vendor-btn v1" onclick="selectVendor('Vendor1',this)">Vendor 1</button>
                            <button type="button" class="vendor-btn v2" onclick="selectVendor('Vendor2',this)">Vendor 2</button>
                            <button type="button" class="vendor-btn v3" onclick="selectVendor('Vendor3',this)">Vendor 3</button>
                            <button type="button" class="vendor-btn v4" onclick="selectVendor('ZMCL',this)">ZMCL</button>
                        </div>
                        <div id="vendorDisplay" style="margin-top:9px;font-size:0.84rem;color:#555;">No vendor selected</div>
                    </div>

                    <div class="card">
                        <h2>📊 Page Info</h2>
                        <div id="pageStatusInfo" style="font-size:0.84rem;color:#555;line-height:1.8;">
                            Select a page to begin
                        </div>
                    </div>

                    <div class="card">
                        <h2>🔒 Confirm &amp; Lock</h2>
                        <p style="font-size:0.8rem;color:#666;margin-bottom:10px;">
                            Permanently lock all signatures.
                        </p>
                        <asp:Button ID="btnConfirm" runat="server" Text="✅ Confirm All Signatures"
                                    CssClass="btn btn-success" OnClick="btnConfirm_Click"
                                    OnClientClick="return confirmPrompt();" />
                    </div>
                </div>

                <!-- RIGHT PANEL -->
                <div class="right-panel">
                    <div class="card">
                        <h2>📄 PDF Preview — Click anywhere to place signature</h2>

                        <div id="modeBanner"></div>
                        <div id="rangeBanner"></div>

                        <div class="page-nav">
                            <button type="button" class="btn btn-primary" onclick="prevPage()">◀ Prev</button>
                            <span id="pageNavInfo" style="color:#555;font-size:0.88rem;">Page 1 of 1</span>
                            <button type="button" class="btn btn-primary" onclick="nextPage()">Next ▶</button>
                        </div>

                        <div id="pdfWrapper">
                            <div id="pdfCanvasContainer">
                                <canvas id="pdfCanvas"></canvas>
                                <div id="signatureOverlay"></div>
                                <div id="pageDisabledOverlay">
                                    <div class="overlay-text" id="overlayText"></div>
                                </div>
                            </div>
                        </div>
                    </div>

                    <!-- Signature Log -->
                    <div class="card">
                        <h2>📝 Signature Log</h2>
                        <div style="overflow-x:auto;">
                            <table class="sig-table">
                                <thead>
                                    <tr>
                                        <th>#</th>
                                        <th>Page</th>
                                        <th>Type</th>
                                        <th>Vendor</th>
                                        <th>X (iText pts)</th>
                                        <th>Y (iText pts)</th>
                                        <th>PDF W (pts)</th>
                                        <th>PDF H (pts)</th>
                                        <th>Date &amp; Time</th>
                                        <th>Action</th>
                                    </tr>
                                </thead>
                                <tbody id="sigTableBody"></tbody>
                            </table>
                        </div>
                    </div>
                </div>
            </div>
        </asp:Panel>

        <asp:Panel ID="pnlConfirmed" runat="server" Visible="false">
            <div class="confirmed-banner">
                ✅ All signatures confirmed &amp; locked!<br/>
                <small style="font-weight:normal;">Document is read-only.</small>
            </div>
        </asp:Panel>

    </div>
</form>

<script>
    pdfjsLib.GlobalWorkerOptions.workerSrc =
        'https://cdnjs.cloudflare.com/ajax/libs/pdf.js/3.11.174/pdf.worker.min.js';
</script>

<script>
    // ================================================================
    //  STATE
    // ================================================================
    var pdfDoc = null;
    var currentPage = 1;
    var totalPages = parseInt('<%= hfTotalPages.Value %>') || 0;
    var documentId = parseInt('<%= hfDocumentID.Value %>') || 0;
    var pdfName = '<%= System.Web.HttpUtility.JavaScriptStringEncode(hfPDFName.Value) %>';
var savedFile      = '<%= hfSavedFile.Value %>';
var selectedVendor = '';
var isDocConfirmed = false;

// pageSignatures[pg] = [ {sigId, vendor, xPx, yPx, canvasW, canvasH, isCopy} ]
var pageSignatures = {};
var pageDisabled   = {};
var pageConfirmed  = {};

// Range state
var page1Signed    = false;   // Page 1 pe koi bhi sign hua?
var rangeFrom      = 0;       // Selected range start
var rangeTo        = 0;       // Selected range end
var rangeActive    = false;   // Range mode on hai?

// PDF.js render scale — same value as in renderPage()
// iTextSharp conversion uses this to get original PDF point coordinates
var PDF_RENDER_SCALE = 1.2;

// Stores original PDF page dimensions in points (set when page renders)
// pdfPagePoints[pg] = { width: W, height: H }
var pdfPagePoints = {};

var VENDOR_CLASS = {'Vendor1':'v1','Vendor2':'v2','Vendor3':'v3','ZMCL':'v4'};
var VENDOR_COLOR = {'Vendor1':'#e53935','Vendor2':'#43a047','Vendor3':'#fb8c00','ZMCL':'#8e24aa'};

// ================================================================
//  INIT
// ================================================================
window.onload = function () {
    var confirmed = '<%= pnlConfirmed.Visible ? "1":"0" %>' === '1';
        if (confirmed) { isDocConfirmed = true; updateSteps(4); return; }

        if (totalPages > 0 && documentId > 0) {
            buildPageList();
            loadPDF();
            refreshSignatureTable();
            updateSteps(2);
        } else {
            updateSteps(1);
        }
    };

    function updateSteps(active) {
        for (var i = 1; i <= 4; i++) {
            var el = document.getElementById('step' + i);
            if (!el) continue;
            el.className = 'step' + (i < active ? ' done' : (i === active ? ' active' : ''));
        }
    }

    function previewFile(inp) {
        if (inp.files.length)
            document.getElementById('selFileName').textContent = '📄 ' + inp.files[0].name;
    }

    // ================================================================
    //  BUILD PAGE LIST (pills)
    // ================================================================
    function buildPageList() {
        var c = document.getElementById('pageList');
        c.innerHTML = '';
        for (var i = 1; i <= totalPages; i++) {
            (function (pg) {
                var pill = document.createElement('span');
                pill.className = 'page-pill';
                pill.id = 'pill_' + pg;
                pill.textContent = 'Pg ' + pg;
                pill.title = 'Go to page ' + pg;
                pill.onclick = function () { showPage(pg); };
                c.appendChild(pill);
            })(i);
        }
        refreshAllPills();
    }

    function refreshAllPills() {
        for (var i = 1; i <= totalPages; i++) refreshPill(i);
    }

    function refreshPill(pg) {
        var pill = document.getElementById('pill_' + pg);
        if (!pill) return;

        if (pageConfirmed[pg]) {
            pill.className = 'page-pill confirmed';
        } else if (pageDisabled[pg]) {
            pill.className = 'page-pill disabled';
        } else if (pg === currentPage) {
            pill.className = 'page-pill active';
        } else if (rangeActive && pg >= rangeFrom && pg <= rangeTo) {
            pill.className = 'page-pill in-range';
        } else if ((pageSignatures[pg] || []).length > 0) {
            pill.className = 'page-pill signed';
        } else {
            pill.className = 'page-pill';
        }
    }

    // ================================================================
    //  PDF LOAD & RENDER
    // ================================================================
    function loadPDF() {
        if (!savedFile) return;
        showLoader(true);
        var pdfUrl = 'PdfServe.ashx?file=' + encodeURIComponent(savedFile);
        pdfjsLib.getDocument(pdfUrl).promise
            .then(function (pdf) {
                pdfDoc = pdf;
                showPage(1);
                showLoader(false);
            })
            .catch(function (e) {
                showLoader(false);
                console.error(e);
                alert('PDF preview error: ' + (e.message || e));
            });
    }

    function renderPage(pg) {
        if (!pdfDoc) return;
        showLoader(true);
        pdfDoc.getPage(pg).then(function (page) {
            var vp = page.getViewport({ scale: 1.2 });
            var cv = document.getElementById('pdfCanvas');
            cv.width = vp.width;
            cv.height = vp.height;

            // Store original PDF page size in points (unscaled)
            // PDF.js viewport at scale=1.0 gives original point dimensions
            var vpOriginal = page.getViewport({ scale: 1.0 });
            pdfPagePoints[pg] = { width: vpOriginal.width, height: vpOriginal.height };
            page.render({ canvasContext: cv.getContext('2d'), viewport: vp }).promise
                .then(function () {
                    showLoader(false);
                    document.getElementById('pageNavInfo').textContent = 'Page ' + pg + ' of ' + totalPages;
                    renderMarkers(pg);
                    updateDisabledOverlay(pg);
                    updateStatusPanel(pg);
                    updateBanners(pg);
                    refreshAllPills();
                });
        });
    }

    // ================================================================
    //  BANNERS
    // ================================================================
    function updateBanners(pg) {
        var mb = document.getElementById('modeBanner');
        var rb = document.getElementById('rangeBanner');

        // Main mode banner
        if (pg === 1) {
            mb.style.display = 'block';
            mb.innerHTML = '🖱️ <b>Page 1 — Dynamic:</b> Select vendor and click anywhere to place signature.';
        } else if (rangeActive && pg >= rangeFrom && pg <= rangeTo) {
            mb.style.display = 'block';
            mb.innerHTML = '📋 <b>Range Page ' + pg + ':</b> Sign here → auto-copies to pages ' + rangeFrom + '–' + rangeTo + '.';
        } else {
            mb.style.display = 'block';
            mb.innerHTML = '🖱️ <b>Page ' + pg + ' — Dynamic:</b> Select vendor and click anywhere to sign.';
        }

        // Range info banner
        if (rangeActive) {
            rb.style.display = 'block';
            rb.innerHTML = '📌 Range active: Pages <b>' + rangeFrom + ' to ' + rangeTo + '</b>. ' +
                'Sign on any page in range → copies to all other pages in range automatically.';
        } else {
            rb.style.display = 'none';
        }
    }

    // ================================================================
    //  PAGE NAVIGATION
    // ================================================================
    function showPage(pg) {
        currentPage = pg;
        renderPage(pg);
    }
    function prevPage() { if (currentPage > 1) showPage(currentPage - 1); }
    function nextPage() { if (currentPage < totalPages) showPage(currentPage + 1); }

    // ================================================================
    //  RANGE PANEL — appears after page 1 signed
    // ================================================================
    function checkShowRangePanel() {
        // Only show if: page 1 has at least 1 signature AND totalPages > 1
        if (!page1Signed || totalPages <= 1) return;

        var panel = document.getElementById('rangePanel');
        panel.style.display = 'block';

        // Fill dropdowns — from page 2 to totalPages
        var fromSel = document.getElementById('rangeFrom');
        var toSel = document.getElementById('rangeTo');
        fromSel.innerHTML = '';
        toSel.innerHTML = '';

        for (var i = 2; i <= totalPages; i++) {
            var o1 = document.createElement('option');
            o1.value = i; o1.textContent = 'Page ' + i;
            fromSel.appendChild(o1);

            var o2 = document.createElement('option');
            o2.value = i; o2.textContent = 'Page ' + i;
            toSel.appendChild(o2);
        }

        // Default: from=2, to=last
        fromSel.value = 2;
        toSel.value = totalPages;

        updateRangeHint();
        fromSel.onchange = updateRangeHint;
        toSel.onchange = updateRangeHint;
    }

    function updateRangeHint() {
        var f = parseInt(document.getElementById('rangeFrom').value);
        var t = parseInt(document.getElementById('rangeTo').value);
        var hint = document.getElementById('rangeHint');

        if (f > t) {
            hint.style.display = 'block';
            hint.style.borderColor = '#e53935';
            hint.style.color = '#c62828';
            hint.textContent = '⚠ "From" page must be less than "To" page.';
            return;
        }

        hint.style.display = 'block';
        hint.style.borderColor = '#1976d2';
        hint.style.color = '#1565c0';
        hint.textContent = 'Sign on page ' + f + ' → signature will auto-copy to pages ' + f + ' through ' + t + ' (' + (t - f + 1) + ' pages total).';
    }

    function applyRange() {
        var f = parseInt(document.getElementById('rangeFrom').value);
        var t = parseInt(document.getElementById('rangeTo').value);

        if (f > t) {
            alert('"From" page must be less than or equal to "To" page.');
            return;
        }

        rangeFrom = f;
        rangeTo = t;
        rangeActive = true;

        document.getElementById('rangePanel').style.display = 'none';
        refreshAllPills();
        updateSteps(3);

        // Go to first page of range
        showPage(rangeFrom);
        alert('Range set: Pages ' + rangeFrom + ' to ' + rangeTo + '.\nNow sign on page ' + rangeFrom + ' — it will copy to all pages in the range.');
    }

    function skipRange() {
        rangeActive = false;
        rangeFrom = 0;
        rangeTo = 0;
        document.getElementById('rangePanel').style.display = 'none';
        showPage(2);
    }

    // ================================================================
    //  CANVAS CLICK — Place Signature (ALL pages dynamic)
    // ================================================================
    document.getElementById('pdfCanvas').addEventListener('click', function (e) {
        if (isDocConfirmed) return;
        if (!selectedVendor) { alert('Please select a vendor first!'); return; }
        if (pageDisabled[currentPage]) { alert('Page ' + currentPage + ' has max 4 signatures.'); return; }
        if (pageConfirmed[currentPage]) { alert('Page is confirmed and locked.'); return; }

        var rect = this.getBoundingClientRect();

        // Browser pixel position within canvas
        var scaleX = this.width / rect.width;
        var scaleY = this.height / rect.height;
        var xPxRaw = (e.clientX - rect.left) * scaleX;
        var yPxRaw = (e.clientY - rect.top) * scaleY;

        // ── iTextSharp-ready Point Coordinates ──
        // PDF.js renders at scale 1.2, so divide by 1.2 to get original PDF points
        // iTextSharp Y-axis is FLIPPED: (0,0) = bottom-left, so subtract from page height
        var pdfPts = pdfPagePoints[currentPage] || { width: this.width / PDF_RENDER_SCALE, height: this.height / PDF_RENDER_SCALE };
        var iTextX = Math.round(xPxRaw / PDF_RENDER_SCALE);                        // X: left to right (same)
        var iTextY = Math.round(pdfPts.height - (yPxRaw / PDF_RENDER_SCALE));      // Y: flip axis

        // Store original PDF point dimensions (not canvas pixels)
        // These are the actual PDF page size in points — useful for iTextSharp
        var canvasW = Math.round(pdfPts.width);    // PDF page width  in points
        var canvasH = Math.round(pdfPts.height);   // PDF page height in points

        // Use iTextSharp coordinates for DB storage
        var xPx = iTextX;
        var yPx = iTextY;

        if (rangeActive && currentPage >= rangeFrom && currentPage <= rangeTo) {
            // ── CHANGE 1: Range mode — sign once, copy to all ──
            placeSignatureWithCopy(currentPage, selectedVendor, xPx, yPx, canvasW, canvasH);
        } else {
            // Normal single page signature
            placeSignatureAjax(currentPage, selectedVendor, xPx, yPx, canvasW, canvasH, false);
        }
    });

    // ================================================================
    //  PLACE SIGNATURE + COPY TO RANGE
    // ================================================================
    function placeSignatureWithCopy(page, vendor, xPx, yPx, canvasW, canvasH) {
        showLoader(true);

        // 1. Save original signature on clicked page
        var url = 'SignatureHandler.ashx?action=place' +
            '&docId=' + documentId +
            '&pdfName=' + encodeURIComponent(pdfName) +
            '&page=' + page +
            '&vendor=' + encodeURIComponent(vendor) +
            '&x=' + xPx +
            '&y=' + yPx +
            '&canvasW=' + canvasW +
            '&canvasH=' + canvasH +
            '&isCopy=0';

        fetch(url).then(function (r) { return r.json(); })
            .then(function (data) {
                if (!data.success) {
                    showLoader(false);
                    alert('Error: ' + data.message);
                    return;
                }

                // Add to local state — original
                addToLocalState(page, data.signatureId, vendor, xPx, yPx, canvasW, canvasH, false);
                addRowToTable(data.signatureId, page, 'Original', vendor, xPx, yPx, canvasW, canvasH, data.signedOn, false);
                checkPage1Signed(page);

                // 2. Now copy to all OTHER pages in range
                var copyPages = [];
                for (var p = rangeFrom; p <= rangeTo; p++) {
                    if (p !== page) copyPages.push(p);
                }

                if (copyPages.length === 0) {
                    showLoader(false);
                    renderMarkers(currentPage);
                    updateDisabledOverlay(page);
                    refreshAllPills();
                    updateStatusPanel(page);
                    return;
                }

                // Copy sequentially
                copySigToPages(copyPages, 0, vendor, xPx, yPx, canvasW, canvasH, function () {
                    showLoader(false);
                    renderMarkers(currentPage);
                    refreshAllPills();
                    updateStatusPanel(currentPage);
                });
            })
            .catch(function (err) {
                showLoader(false);
                console.error(err);
                alert('Network error.');
            });
    }

    function copySigToPages(pages, idx, vendor, xPx, yPx, canvasW, canvasH, onDone) {
        if (idx >= pages.length) { onDone(); return; }

        var pg = pages[idx];
        var url = 'SignatureHandler.ashx?action=place' +
            '&docId=' + documentId +
            '&pdfName=' + encodeURIComponent(pdfName) +
            '&page=' + pg +
            '&vendor=' + encodeURIComponent(vendor) +
            '&x=' + xPx +
            '&y=' + yPx +
            '&canvasW=' + canvasW +
            '&canvasH=' + canvasH +
            '&isCopy=1';

        fetch(url).then(function (r) { return r.json(); })
            .then(function (data) {
                if (data.success) {
                    addToLocalState(pg, data.signatureId, vendor, xPx, yPx, canvasW, canvasH, true);
                    addRowToTable(data.signatureId, pg, 'Copied', vendor, xPx, yPx, canvasW, canvasH, data.signedOn, false);
                }
                copySigToPages(pages, idx + 1, vendor, xPx, yPx, canvasW, canvasH, onDone);
            })
            .catch(function () {
                copySigToPages(pages, idx + 1, vendor, xPx, yPx, canvasW, canvasH, onDone);
            });
    }

    // ================================================================
    //  PLACE SINGLE SIGNATURE (normal pages)
    // ================================================================
    function placeSignatureAjax(page, vendor, xPx, yPx, canvasW, canvasH, isCopy) {
        showLoader(true);
        var url = 'SignatureHandler.ashx?action=place' +
            '&docId=' + documentId +
            '&pdfName=' + encodeURIComponent(pdfName) +
            '&page=' + page +
            '&vendor=' + encodeURIComponent(vendor) +
            '&x=' + xPx +
            '&y=' + yPx +
            '&canvasW=' + canvasW +
            '&canvasH=' + canvasH +
            '&isCopy=' + (isCopy ? 1 : 0);

        fetch(url).then(function (r) { return r.json(); })
            .then(function (data) {
                showLoader(false);
                if (data.success) {
                    addToLocalState(page, data.signatureId, vendor, xPx, yPx, canvasW, canvasH, isCopy);
                    renderMarkers(page);
                    updateDisabledOverlay(page);
                    refreshAllPills();
                    updateStatusPanel(page);
                    addRowToTable(data.signatureId, page, 'Original', vendor, xPx, yPx, canvasW, canvasH, data.signedOn, false);
                    checkPage1Signed(page);
                    updateSteps(3);
                } else {
                    alert('Error: ' + data.message);
                }
            })
            .catch(function (err) {
                showLoader(false);
                console.error(err);
                alert('Network error.');
            });
    }

    function addToLocalState(page, sigId, vendor, xPx, yPx, canvasW, canvasH, isCopy) {
        if (!pageSignatures[page]) pageSignatures[page] = [];
        pageSignatures[page].push({
            sigId: sigId, vendor: vendor,
            xPx: xPx, yPx: yPx,
            canvasW: canvasW, canvasH: canvasH,
            isCopy: isCopy
        });
        if (pageSignatures[page].length >= 4) pageDisabled[page] = true;
    }

    function checkPage1Signed(page) {
        if (page === 1 && !page1Signed) {
            page1Signed = true;
            checkShowRangePanel();
        }
    }

    // ================================================================
    //  RENDER SIGNATURE MARKERS
    // ================================================================
    function renderMarkers(pg) {
        var overlay = document.getElementById('signatureOverlay');
        overlay.innerHTML = '';
        var sigs = pageSignatures[pg] || [];

        sigs.forEach(function (s) {
            var div = document.createElement('div');
            div.className = 'sig-marker ' + (VENDOR_CLASS[s.vendor] || '') + (s.isCopy ? ' copied' : '');
            div.style.left = s.xPx + 'px';
            div.style.top = s.yPx + 'px';

            var label = '✍ ' + s.vendor;
            if (s.isCopy) label += ' [copy]';
            label += ' (' + s.xPx + 'px, ' + s.yPx + 'px)';
            div.innerHTML = label;

            // Delete button (only if not confirmed)
            if (!pageConfirmed[pg] && !isDocConfirmed) {
                var x = document.createElement('i');
                x.className = 'del-x';
                x.textContent = ' ✕';
                x.title = 'Remove';
                (function (sig) {
                    x.onclick = function (e) {
                        e.stopPropagation();
                        if (confirm('Remove ' + sig.vendor + ' signature?'))
                            deleteSignatureAjax(sig.sigId, pg);
                    };
                })(s);
                div.appendChild(x);
            }
            overlay.appendChild(div);
        });
    }

    // ================================================================
    //  DELETE SIGNATURE
    // ================================================================
    function deleteSignatureAjax(sigId, page) {
        showLoader(true);
        fetch('SignatureHandler.ashx?action=delete&sigId=' + sigId + '&docId=' + documentId + '&page=' + page)
            .then(function (r) { return r.json(); })
            .then(function (data) {
                showLoader(false);
                if (data.success) {
                    pageSignatures[page] = (pageSignatures[page] || []).filter(function (s) { return s.sigId !== sigId; });
                    if (pageSignatures[page].length < 4) pageDisabled[page] = false;
                    renderMarkers(page);
                    updateDisabledOverlay(page);
                    refreshAllPills();
                    updateStatusPanel(page);
                    var row = document.getElementById('sigrow_' + sigId);
                    if (row) row.remove();
                    renumberTable();

                    // If page 1 has no more sigs, reset range panel
                    if (page === 1 && (pageSignatures[1] || []).length === 0) {
                        page1Signed = false;
                        rangeActive = false;
                        document.getElementById('rangePanel').style.display = 'none';
                        document.getElementById('rangeBanner').style.display = 'none';
                    }
                } else {
                    alert(data.message);
                }
            })
            .catch(function () { showLoader(false); });
    }

    // ================================================================
    //  PAGE OVERLAY
    // ================================================================
    function updateDisabledOverlay(pg) {
        var el = document.getElementById('pageDisabledOverlay');
        var txt = document.getElementById('overlayText');
        if (pageConfirmed[pg]) {
            el.style.display = 'flex';
            txt.textContent = '✅ Page Confirmed & Locked';
            txt.style.color = '#2e7d32'; txt.style.borderColor = '#43a047';
        } else if (pageDisabled[pg]) {
            el.style.display = 'flex';
            txt.textContent = '🔒 Max 4 Signatures — Page Full';
            txt.style.color = '#c62828'; txt.style.borderColor = '#e53935';
        } else {
            el.style.display = 'none';
        }
    }

    // ================================================================
    //  STATUS PANEL
    // ================================================================
    function updateStatusPanel(pg) {
        var sigs = pageSignatures[pg] || [];
        var inRange = rangeActive && pg >= rangeFrom && pg <= rangeTo;
        document.getElementById('pageStatusInfo').innerHTML =
            '<b>Page:</b> ' + pg + ' / ' + totalPages + '<br>' +
            '<b>Mode:</b> ' + (inRange ? '<span style="color:#e65100">📋 In Range (' + rangeFrom + '–' + rangeTo + ')</span>' : '<span style="color:#1565c0">🖱️ Dynamic</span>') + '<br>' +
            '<b>Signatures:</b> ' + sigs.length + ' / 4<br>' +
            '<b>Status:</b> ' +
            (pageConfirmed[pg] ? '✅ Confirmed' :
                pageDisabled[pg] ? '🔒 Full' : '✏️ Active');
    }

    // ================================================================
    //  VENDOR SELECTION
    // ================================================================
    function selectVendor(name, btn) {
        selectedVendor = name;
        document.querySelectorAll('.vendor-btn').forEach(function (b) { b.classList.remove('active'); });
        btn.classList.add('active');
        document.getElementById('vendorDisplay').innerHTML =
            '<b>Selected:</b> <span style="color:' + VENDOR_COLOR[name] + ';font-weight:bold">' + name + '</span>';
    }

    // ================================================================
    //  SIGNATURE TABLE
    // ================================================================
    function refreshSignatureTable() {
        fetch('SignatureHandler.ashx?action=list&docId=' + documentId)
            .then(function (r) { return r.json(); })
            .then(function (data) {
                if (!data.signatures) return;
                var tbody = document.getElementById('sigTableBody');
                tbody.innerHTML = '';
                data.signatures.forEach(function (s, i) {
                    if (!pageSignatures[s.page]) pageSignatures[s.page] = [];
                    pageSignatures[s.page].push({
                        sigId: s.id, vendor: s.vendor,
                        xPx: s.x, yPx: s.y,
                        canvasW: s.canvasW, canvasH: s.canvasH,
                        isCopy: s.isCopy
                    });
                    if ((pageSignatures[s.page] || []).length >= 4) pageDisabled[s.page] = true;
                    pageConfirmed[s.page] = s.isConfirmed;

                    if (s.page === 1 && !page1Signed) {
                        page1Signed = true;
                    }
                    appendRow(tbody, i + 1, s.id, s.page,
                        s.isCopy ? 'Copied' : 'Original',
                        s.vendor, s.x, s.y, s.canvasW, s.canvasH,
                        s.signedOn, s.isConfirmed);
                });

                if (page1Signed && !isDocConfirmed) checkShowRangePanel();
                refreshAllPills();
            });
    }

    function addRowToTable(sigId, page, type, vendor, x, y, cw, ch, dt, confirmed) {
        var tbody = document.getElementById('sigTableBody');
        appendRow(tbody, tbody.querySelectorAll('tr').length + 1,
            sigId, page, type, vendor, x, y, cw, ch, dt, confirmed);
    }

    function appendRow(tbody, n, sigId, page, type, vendor, x, y, cw, ch, dt, confirmed) {
        var vc = VENDOR_CLASS[vendor] || '';
        var tc = type === 'Copied' ? 'badge-copy' : 'badge-orig';
        var tr = document.createElement('tr');
        tr.id = 'sigrow_' + sigId;
        tr.innerHTML =
            '<td>' + n + '</td>' +
            '<td>' + page + '</td>' +
            '<td><span class="badge ' + tc + '">' + type + '</span></td>' +
            '<td><span class="badge badge-' + vc + '">' + vendor + '</span></td>' +
            '<td><b>' + x + '</b> pts</td>' +
            '<td><b>' + y + '</b> pts</td>' +
            '<td>' + cw + ' pts</td>' +
            '<td>' + ch + ' pts</td>' +
            '<td style="font-size:0.77rem;">' + (dt || new Date().toLocaleString()) + '</td>' +
            '<td>' + (confirmed
                ? '<span style="color:green">✅ Locked</span>'
                : '<button class="btn btn-danger" style="padding:3px 7px;font-size:0.76rem" ' +
                'onclick="deleteSignatureAjax(' + sigId + ',' + page + ')">🗑</button>') + '</td>';
        tbody.appendChild(tr);
    }

    function renumberTable() {
        document.getElementById('sigTableBody').querySelectorAll('tr')
            .forEach(function (r, i) { r.cells[0].textContent = i + 1; });
    }

    // ================================================================
    //  CONFIRM
    // ================================================================
    function confirmPrompt() {
        if (!document.getElementById('sigTableBody').querySelectorAll('tr').length) {
            alert('No signatures placed yet.'); return false;
        }
        return confirm('Confirm & LOCK all signatures permanently? Cannot be undone.');
    }

    // ================================================================
    //  UTILITY
    // ================================================================
    function showLoader(v) {
        document.getElementById('loader').style.display = v ? 'flex' : 'none';
    }
</script>
</body>
</html>
