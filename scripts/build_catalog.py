#!/usr/bin/env python3
"""Generate the native catalog. Add new fields/tables at the end; IDs are positional."""
from pathlib import Path
import xml.etree.ElementTree as ET

TABLES = {
    "Venues": "code:u labelText:a location:a latitude:r longitude:r",
    "Rooms": "code:u venueID:i labelText:a curfew:i accessible:b soundNote:a hireCents:i",
    "Layouts": "code:u roomID:i labelText:a capacity:i setupMin:i strikeMin:i",
    "Pools": "code:u venueID:i kind:a quantity:i",
    "Events": "code:u labelText:a clientName:a kind:a headcount:i startMin:i endMin:i layoutID:i phase:a budgetCents:i accessNeeded:b notes:a revisionNo:i avUnits:i",
    "Bookings": "code:u eventID:i roomID:i holdStart:i holdEnd:i",
    "Allocations": "code:u eventID:i poolID:i quantity:i holdStart:i holdEnd:i",
    "Revisions": "code:u eventID:i revisionNo:i venueLabel:a roomLabel:a layoutLabel:a eventLabel:a clientLabel:a headcount:i startMin:i endMin:i totalCents:i depositCents:i interimCents:i cancelNearPct:i cancelFarPct:i cancelCutoffDays:i issueDate:a",
    "RateLines": "code:u revisionID:i labelText:a quantity:i unitCents:i",
    "Variations": "code:u eventID:i baseRevision:i desiredLayoutID:i headcount:i phase:a deltaCents:i acceptedDate:a",
    "Checks": "code:u eventID:i labelText:a state:a actor:a noteText:a",
    "Milestones": "code:u eventID:i offsetMin:i labelText:a team:a supplier:a",
    "Ledger": "code:u eventID:i kind:a amountCents:i dateText:a memo:a",
    "CloseOuts": "code:u eventID:i actualHeadcount:i incident:a equipmentNote:a supplierScore:i costCents:i revenueCents:i",
    "Audit": "code:u eventID:i labelText:a dateText:a",
    "SeedFlags": "code:u",
    "Shifts": "code:u eventID:i roleName:a startOffset:i endOffset:i crew:i provider:a",
}

RELATIONS = [
    ("Rooms", "venueID", "Venues", "venue", "rooms"),
    ("Layouts", "roomID", "Rooms", "room", "layouts"),
    ("Pools", "venueID", "Venues", "venue", "pools"),
    ("Events", "layoutID", "Layouts", "layout", "events"),
    ("Bookings", "eventID", "Events", "eventRecord", "bookings"),
    ("Bookings", "roomID", "Rooms", "room", "bookings"),
    ("Allocations", "eventID", "Events", "eventRecord", "allocations"),
    ("Allocations", "poolID", "Pools", "pool", "allocations"),
    ("Revisions", "eventID", "Events", "eventRecord", "revisions"),
    ("RateLines", "revisionID", "Revisions", "revision", "lines"),
    ("Variations", "eventID", "Events", "eventRecord", "variations"),
    ("Variations", "desiredLayoutID", "Layouts", "desiredLayout", "variations"),
    ("Checks", "eventID", "Events", "eventRecord", "checks"),
    ("Milestones", "eventID", "Events", "eventRecord", "milestones"),
    ("Ledger", "eventID", "Events", "eventRecord", "ledger"),
    ("CloseOuts", "eventID", "Events", "eventRecord", "closeOuts"),
    ("Audit", "eventID", "Events", "eventRecord", "history"),
    ("Shifts", "eventID", "Events", "eventRecord", "shifts"),
]


def uid(prefix, table=0, field=0):
    return f"{prefix}{table:03}{field:04}".ljust(32, "0")


def main():
    root = ET.Element("base", name="VenueOps", uuid=uid("B"), collation_locale="en-gb")
    ET.SubElement(root, "schema", name="DEFAULT_SCHEMA")
    fields, tables, indexes = {}, {}, []
    foreign = {(source, key) for source, key, *_ in RELATIONS}
    for ti, (name, columns) in enumerate(TABLES.items(), 1):
        tables[name] = uid("A", ti)
        table = ET.SubElement(root, "table", name=name, uuid=tables[name], id=str(ti))
        for fi, spec in enumerate(("ID:p " + columns).split(), 1):
            label, kind = spec.split(":")
            fields[name, label] = uid("F", ti, fi)
            typ = {"p": "4", "i": "4", "b": "1", "a": "10", "u": "10", "r": "6"}[kind]
            attrs = {}
            if kind in "au":
                attrs["limiting_length"] = "255"
            if kind in "pu":
                attrs.update(unique="true", not_null="true")
            if kind == "p":
                attrs["autosequence"] = "true"
            if (name, label) not in foreign:
                attrs["never_null"] = "true"
            ET.SubElement(table, "field", name=label, uuid=fields[name, label], id=str(fi), type=typ, **attrs)
            if kind in "pu" or (name, label) in foreign:
                indexes.append((uid("C", ti, fi), name, label, kind in "pu"))
        ET.SubElement(table, "primary_key", field_name="ID", field_uuid=fields[name, "ID"])

    def field_ref(parent, table, column):
        item = ET.SubElement(parent, "field_ref", uuid=fields[table, column], name=column)
        ET.SubElement(item, "table_ref", uuid=tables[table], name=table)

    for ri, (src, fk, dest, single, many) in enumerate(RELATIONS, 1):
        rel = ET.SubElement(root, "relation", uuid=uid("D", ri), name_Nto1=single, name_1toN=many,
                            auto_load_Nto1="false", auto_load_1toN="false", integrity="reject", state="1")
        field_ref(ET.SubElement(rel, "related_field", kind="source"), src, fk)
        field_ref(ET.SubElement(rel, "related_field", kind="destination"), dest, "ID")
    for uuid, table, field, unique in indexes:
        index = ET.SubElement(root, "index", kind="regular", uuid=uuid,
                              type="7" if unique else "3", unique_keys=str(unique).lower())
        field_ref(index, table, field)
    ET.SubElement(ET.SubElement(root, "base_extra"), "journal_file", journal_file_enabled="false")
    ET.indent(root)
    output = Path(__file__).resolve().parents[1] / "Project/Sources/catalog.4DCatalog"
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text('<?xml version="1.0" encoding="UTF-8"?>\n'
                      '<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >\n'
                      + ET.tostring(root, encoding="unicode") + "\n")


if __name__ == "__main__":
    main()
