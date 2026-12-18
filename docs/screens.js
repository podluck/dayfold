const screenLink = document.querySelector(".screen")
const preview = document.querySelector("#preview")
const switches = document.querySelectorAll(".switch a")

for (const link of switches) {
  link.addEventListener("click", event => {
    if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return
    event.preventDefault()
    for (const other of switches) other.removeAttribute("aria-current")
    link.setAttribute("aria-current", "true")
    preview.src = link.href
    preview.alt = link.dataset.alt
    screenLink.href = link.href
    screenLink.setAttribute("aria-label", "Open full-size " + link.textContent + " screenshot")
  })
}
