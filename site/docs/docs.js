const $ = (id) => document.getElementById(id);
const input = $("search"), found = $("found");
let entries = null, chosen = 0;

// Search
async function load() {
  entries ??= fetch("/search.json").then((answer) => answer.json());
  return entries;
}

// The start of the name wins, then a part of the name, another name, and the description
function rank([title, , purpose, others], text) {
  const name = title.toLowerCase();
  if (name === text) return 0;
  if (name.startsWith(text)) return 1;
  if (name.includes(text)) return 2;
  if (others.some((other) => other.toLowerCase().includes(text))) return 3;
  return text.length > 2 && purpose.toLowerCase().includes(text) ? 4 : 9;
}

function choose(at) {
  const links = found.querySelectorAll("a");
  if (!links.length) return;
  chosen = (at + links.length) % links.length;
  links.forEach((link, i) => link.setAttribute("aria-selected", String(i === chosen)));
  links[chosen].scrollIntoView({ block: "nearest" });
}

function close() {
  found.hidden = true;
  input.setAttribute("aria-expanded", "false");
}

async function look() {
  const text = input.value.trim().toLowerCase();
  if (!text) return close();
  const list = (await load()).map((entry) => [rank(entry, text), entry]).filter(([value]) => value < 9)
    .sort((a, b) => a[0] - b[0] || a[1][0].length - b[1][0].length).slice(0, 12);
  if (text !== input.value.trim().toLowerCase()) return;
  found.replaceChildren(...list.map(([value, [title, url, purpose, others]]) => {
    const link = document.createElement("a"), small = document.createElement("small");
    link.href = url;
    link.setAttribute("role", "option");
    small.textContent = value === 3 ? `Also named ${others.join(", ")}` : purpose;
    link.append(title, small);
    return link;
  }));
  if (!list.length) found.append(Object.assign(document.createElement("p"), { textContent: "Nothing has this name" }));
  found.hidden = false;
  input.setAttribute("aria-expanded", "true");
  choose(0);
}

input.addEventListener("input", look);
input.addEventListener("focus", () => { load(); look(); });
input.addEventListener("keydown", (event) => {
  if (event.key === "ArrowDown" || event.key === "ArrowUp") {
    event.preventDefault();
    choose(chosen + (event.key === "ArrowDown" ? 1 : -1));
  } else if (event.key === "Enter") found.querySelectorAll("a")[chosen]?.click();
  else if (event.key === "Escape") input.blur(), close();
});
document.addEventListener("click", (event) => { if (!event.target.closest(".search")) close(); });
document.addEventListener("keydown", (event) => {
  if (event.key !== "/" || event.target.matches("input, textarea")) return;
  event.preventDefault();
  input.focus();
});

// Copy buttons
for (const block of document.querySelectorAll("pre")) {
  const box = document.createElement("div"), button = document.createElement("button");
  box.className = "block";
  button.textContent = "Copy";
  block.replaceWith(box);
  box.append(block, button);
  button.addEventListener("click", async () => {
    await navigator.clipboard.writeText(block.textContent.trimEnd());
    button.textContent = "Copied";
    setTimeout(() => { button.textContent = "Copy"; }, 1500);
  });
}

// The menu
const menu = $("menu"), button = $("menu-button");
button.addEventListener("click", () => button.setAttribute("aria-expanded", String(menu.classList.toggle("open"))));
const current = menu.querySelector("[aria-current]");
if (current) menu.scrollTop = current.offsetTop - menu.clientHeight / 2;

// The heading that you read now
const links = new Map([...document.querySelectorAll(".contents a")].map((link) => [link.hash.slice(1), link]));
const headings = [...links.keys()].map((id) => $(id)).filter(Boolean);
if (headings.length) {
  const mark = () => {
    const last = headings.findLast((heading) => heading.getBoundingClientRect().top < 120) ?? headings[0];
    for (const [id, link] of links) link.classList.toggle("here", id === last.id);
  };
  addEventListener("scroll", mark, { passive: true });
  mark();
}
