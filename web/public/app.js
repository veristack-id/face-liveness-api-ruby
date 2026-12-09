import { $, api, esc, errorBox, rawBlock, previewFileInputs, setSample } from "./common.js";

const SAMPLES = ["liveness-live-1.jpg", "liveness-spoof-1.jpg", "liveness-spoof-2.jpg", "liveness-portrait.jpg"];
const DEFAULT_THRESHOLD = 0.7;
const CHECKS = [
  ["frontal", "Facing the camera", true],
  ["occluded", "Face covered", false],
  ["eyes_closed", "Eyes closed", false],
  ["mouth_open", "Mouth open", false],
  ["small_face", "Face too small", false],
];

previewFileInputs();

const form = $("#liveness-form");
const input = form.querySelector('input[name="image"]');
$("#samples").innerHTML = SAMPLES.map((f) => `<img src="/samples/${f}" title="${f}" alt="">`).join("");
$("#samples").addEventListener("click", (e) => e.target.tagName === "IMG" && setSample(input, e.target.getAttribute("src")));

const thr = $("#thr");
const syncThreshold = () => {
  const v = Number(thr.value);
  $("#thr-val").textContent = v === DEFAULT_THRESHOLD ? `${v.toFixed(2)} (API default)` : v.toFixed(2);
};
thr.addEventListener("input", syncThreshold);

const num = (v, digits) => (typeof v === "number" ? v.toFixed(digits) : "-");
const warnings = (list) => (list?.length ? `<div class="warn">${list.map((w) => esc(w)).join("<br>")}</div>` : "");
const pill = (v, good) =>
  v === undefined || v === null ? '<span class="pill gray">n/a</span>' : `<span class="pill ${v === good ? "" : "bad"}">${v ? "yes" : "no"}</span>`;

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  const out = $("#liveness-out");
  const btn = $(".btn", form);
  const file = input.files[0];
  const fd = new FormData();
  fd.append("image", file);
  // Send a threshold only when it differs from the default, so the API's own policy applies otherwise.
  if (Number(thr.value) !== DEFAULT_THRESHOLD) fd.append("threshold", thr.value);
  btn.disabled = true;
  out.innerHTML = '<p class="hint">Checking...</p>';
  try {
    const r = await api("/face/liveness", { body: fd });
    if (!r.ok) return (out.innerHTML = errorBox(r) + rawBlock(r));
    const d = r.data;
    const live = d.decision === "live";
    const title = d.decision === "no_face" ? "No face found" : live ? "Live person" : "Spoof suspected";
    const c = d.capture_checks;
    const report = c
      ? `<table class="kv">
          ${CHECKS.map(([k, label, good]) => `<tr><td>${label}</td><td>${pill(c[k], good)}</td></tr>`).join("")}
          <tr><td>Quality</td><td><span class="pill ${c.quality === "Low" ? "bad" : ""}">${esc(c.quality ?? "n/a")}</span></td></tr>
          <tr><td>Lighting</td><td><span class="pill ${c.luminance && c.luminance !== "Normal" ? "bad" : ""}">${esc(c.luminance ?? "n/a")}</span></td></tr>
        </table>`
      : '<p class="hint">No capture report for this image.</p>';
    out.innerHTML = `
      <div class="summary ${live ? "" : "bad"}"><b class="big">${title}</b>
        ${typeof d.score === "number" ? `<br>Score <b>${num(d.score, 3)}</b>${d.policy ? `, threshold ${esc(d.policy.threshold)} (${esc(d.policy.source)})` : ""}` : ""}</div>
      <img class="one" src="${URL.createObjectURL(file)}" alt="">
      <h3>Capture report <small class="hint">(after a poor capture, ask for a new selfie instead of rejecting)</small></h3>
      ${report}
      ${warnings(d.warnings)}
      ${rawBlock(r)}`;
  } finally {
    btn.disabled = false;
  }
});
