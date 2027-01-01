#!/usr/bin/env python3
"""Generate the checked-in native forms and event bindings."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "Project/Sources/Forms"
PAPER, INK, RAIL, ACID, DIM, LINE = "#f4f3ed", "#17292d", "#122a2e", "#ef926e", "#475e62", "#c6d2cd"


def obj(kind, x, y, w, h, **data):
    return dict(type=kind, left=x, top=y, width=w, height=h, **data)


def rect(x, y, w, h, color, stroke=None):
    return obj("rectangle", x, y, w, h, fill=color, stroke=stroke or color)


def label(x, y, w, h, value, size=13, color=INK, bold=False):
    return obj("text", x, y, w, h, text=value, fontFamily="Helvetica Neue",
               fontSize=size, stroke=color, fontWeight="bold" if bold else "normal")


def field(x, y, w, h, name, size=13, color=INK, edit=False, multi=False):
    return obj("input", x, y, w, h, dataSource="Form."+name, dataSourceTypeHint="text",
               fontFamily="Helvetica Neue", fontSize=size, stroke=color, fill="#ffffff" if edit else "transparent",
               enterable=edit, multiline="yes" if multi else "no", borderStyle="solid" if edit else "none")


def button(x, y, w, text, name):
    return obj("button", x, y, w, 28, text=text, events=["onClick"], method=f"ObjectMethods/{name}.4dm")


def save(name, width, height, objects, **extras):
    directory = ROOT / name
    directory.mkdir(parents=True, exist_ok=True)
    form = {"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed",
            "width": width, "height": height, "rightMargin": 0, "bottomMargin": 0,
            "pages": [{"objects": {}}, {"objects": objects}], **extras}
    (directory / "form.4DForm").write_text(json.dumps(form, indent=2) + "\n")


def desktop():
    o = {}
    o["canvas"] = rect(0, 0, 1140, 698, PAPER)
    o["rail"] = rect(0, 0, 176, 698, RAIL)
    o["mark"] = rect(20, 27, 15, 15, ACID)
    o["brand"] = label(43, 17, 120, 31, "VenueOps", 24, "#ffffff", True)
    o["group"] = label(20, 56, 143, 18, "LANTERN HOUSE GROUP", 9, "#c5e1dc", True)
    o["navLabel"] = label(20, 115, 144, 17, "WORKSPACES", 10, ACID, True)
    routes = [("Pipeline", "Enquiry pipeline"), ("Calendar", "Venue calendar"), ("Change", "Change desk"),
              ("Production", "Production plan"), ("Finance", "Contract & ledger"), ("Reference", "Rooms & stock"),
              ("Guide", "Guided demo")]
    for i, (name, title) in enumerate(routes):
        o["nav"+name] = button(17, 139+i*42, 142, title, "nav"+name)
    o["foot"] = label(19, 566, 148, 45, "BRISTOL  /  OPERATIONS\nSYNTHETIC DEMO DATA", 9, "#c5e1dc", True)
    o["theme"] = button(18, 641, 140, "Appearance", "theme")
    o["kicker"] = label(200, 23, 600, 21, "VENUE OPERATIONS  /  BRISTOL PORTFOLIO", 10, "#9e482b", True)
    o["title"] = field(199, 49, 914, 48, "heading", 37)
    o["subtitle"] = field(201, 98, 900, 27, "subtitle", 14, DIM)
    for i in range(3):
        x = 200+i*307
        o[f"card{i}"] = rect(x, 136, 294, 70, "#fcfdf8", LINE)
        o[f"metric{i}"] = field(x+13, 144, 270, 20, f"metric{i}", 11, DIM)
        o[f"value{i}"] = field(x+12, 164, 274, 36, f"value{i}", 23)
    o["searchLabel"] = label(200, 220, 105, 24, "FIND EVENTS", 10, DIM, True)
    o["search"] = field(305, 219, 211, 26, "search", edit=True)
    o["apply"] = button(525, 217, 61, "Find", "apply")
    o["pin"] = button(592, 217, 65, "Pin filter", "pin")
    o["list"] = obj("listbox", 200, 255, 457, 357, listboxType="collection", dataSource="Form.rows",
                    currentItemSource="Form.selected", rowHeight="30px", verticalAlign="middle",
                    events=["onSelectionChange"], method="ObjectMethods/list.4dm", singleClickEdit=False,
                    columns=[dict(name=f"col{i}", dataSource=f"This.{prop}", width=w,
                                  header={"name": f"hdr{i}", "text": title})
                             for i, (prop, w, title) in enumerate([("ref", 77, "Ref"), ("label", 238, "Event"), ("state", 133, "State / slot")])])
    o["panel"] = rect(674, 219, 433, 393, "#fcfdf8", LINE)
    o["panelKicker"] = label(690, 228, 400, 19, "SELECTED EVENT  /  LIVE RECORD", 10, "#9e482b", True)
    o["focus"] = field(688, 251, 398, 34, "focus", 22)
    o["detail"] = field(690, 289, 400, 224, "detail", 13, INK, multi=True)
    o["argument"] = field(690, 515, 401, 26, "argument", edit=True)
    for i in range(3):
        o[f"action{i}"] = button(690+i*133, 565, 128, "Action", f"action{i}")
    o["feedbackBand"] = rect(200, 624, 907, 53, "#dfebe5")
    o["feedback"] = field(211, 633, 880, 34, "feedback", 13, INK, multi=True)
    save("VenueDesk", 1140, 698, o, windowTitle="VenueOps — Lantern House Group",
         method="method.4dm", events=["onLoad", "onCloseBox"])
    target = ROOT / "VenueDesk/ObjectMethods"
    target.mkdir(exist_ok=True)
    for name, _ in routes:
        (target / f"nav{name}.4dm").write_text(f'VenueDeskEvent("nav"; "{name}")\n')
    for name in ("theme", "apply", "pin", "list", "action0", "action1", "action2"):
        (target / f"{name}.4dm").write_text(f'VenueDeskEvent("{name}"; "")\n')


def report():
    o = {"banner": rect(0, 0, 505, 125, RAIL),
         "rule": rect(0, 124, 505, 5, "#ca6748"),
         "brand": label(22, 18, 460, 24, "VENUEOPS    /    LANTERN HOUSE GROUP", 13, ACID, True),
         "title": field(20, 47, 465, 49, "title", 32, "#ffffff"),
         "ref": field(23, 97, 455, 20, "reference", 12, "#d3eae3"),
         "byline": field(23, 149, 455, 28, "byline", 16),
         "rule2": rect(23, 184, 459, 1, LINE),
         "body": field(22, 204, 461, 396, "body", 12, multi=True),
         "totalRule": rect(23, 606, 459, 2, "#ca6748"),
         "summary": field(23, 618, 459, 34, "summary", 17),
         "foot": label(23, 668, 459, 20, "OPERATIONS COPY  /  SYNTHETIC DEMONSTRATION", 9, DIM, True),
         "end": rect(0, 701, 505, 1, "#ffffff")}
    for name in ("title", "ref"):
        o[name]["fill"] = RAIL
    for name in ("byline", "body", "summary"):
        o[name]["fill"] = "#ffffff"
    save("VenuePrint", 505, 702, o, printSettings={"orientation": "portrait"},
         markerHeader=0, markerBody=702, markerFooter=702)


if __name__ == "__main__":
    desktop()
    report()
