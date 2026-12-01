> 🌐 [Lire en français](../fr/Export-and-import.md) · [🏠 Home](../Home.md)

# 🔁 Share profiles, sheets by AI

Two windows, two uses. An add-on cannot write files: everything goes through a **text box** you copy (Ctrl+C) or paste into (Ctrl+V). Nothing changes before **Apply**, and each window has its own **Undo last import**.

## 🤝 Share profiles
**Share** button at the bottom of the window, **Share profiles…** in the profiles window, or `/gam share`.

**Give profiles to a friend**
1. Tick the profiles to give (Leveling, Dungeon, your own…); **Tick all / Untick all** help.
2. **Export ticked profiles**: the text (`GAM-REGLAGES:1`…) is selected, **Ctrl+C**, send it.

**Get profiles**
1. Paste the text you got, **Check pasted text**.
2. The preview shows **one box per profile** (added or replaced): untick the ones you do not want, then **Apply**.

**Move to another PC**: also tick **With my personal backup** (notes, tags, usefulness, favourites, locks, current profile, changed settings).

The text ends with a check line: if it was cut or edited, it is refused.

## 🤖 Sheets by AI
**With an AI** button under the sheet (next to **Edit sheet**, which fills one sheet yourself), or `/gam ai`.
1. Pick **Prompt: every add-on** or **no sheet only**, then **Prompt for an AI**, Ctrl+C.
2. Paste it in any AI (Claude, Gemini, ChatGPT…): it looks up each add-on on the Internet, checks whether it works on Forever and returns a **block** `GAM-FICHES:1` … `GAM-FIN`.
3. Paste that block, **Check pasted text**: the preview shows every field, old → new. Untick what you do not want (French, English, links, ranking), then **Apply**.

Imported sheets are shown **on top of** the shipped sheets ("imported sheet" badge); what you edited yourself in game still comes first. **Back to original sheets** removes them all.

## 🛡️ Safety
Nothing is ever run: the text is only read. Every line is checked (format, version, known fields, length, CurseForge links only, known categories, date); at the slightest doubt the text is refused with the line number. A text pasted in the wrong window is refused with the name of the right one.

## ⌨️ Commands
`/gam share` · `/gam share export` · `/gam share undo` · `/gam ai` · `/gam ai prompt` · `/gam ai undo` · `/gam ai original`.
