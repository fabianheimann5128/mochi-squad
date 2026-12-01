import Foundation
@testable import MochiSquad

/// Boards as an agent would write them, for tests and pictures.
enum BoardSamples {
    static let mindmap = #"""
    {"title":"Marketingstrategie Café Nordlicht","layout":"mindmap","center":"c","nodes":[
     {"id":"c","text":"Marketingstrategie","detail":"Café Nordlicht","shape":"circle"},
     {"id":"z","text":"Zielgruppe","icon":"🎯"},{"id":"z1","text":"Studierende in der Nähe","parent":"z","shape":"sticky"},{"id":"z2","text":"Remote-Worker am Vormittag","parent":"z","shape":"sticky"},
     {"id":"k","text":"Kanäle","icon":"📣"},{"id":"k1","text":"Instagram Reels","parent":"k"},{"id":"k2","text":"Google Maps Profil","parent":"k"},{"id":"k3","text":"Flyer an der Uni","parent":"k"},
     {"id":"a","text":"Angebote","icon":"☕️"},{"id":"a1","text":"Lern-Flatrate 9 €","parent":"a","shape":"pill"},{"id":"a2","text":"Happy Hour 15–17 Uhr","parent":"a","shape":"pill"},
     {"id":"m","text":"Messen","icon":"📈"},{"id":"m1","text":"Neue Gäste pro Woche","parent":"m"},{"id":"m2","text":"Bewertungen","parent":"m"}]}
    """#

    static let rings = #"""
    {"title":"Wer ist betroffen?","layout":"rings","center":"me","nodes":[
     {"id":"me","text":"Neues Produkt","shape":"circle","color":"purple"},
     {"id":"t","text":"Team","ring":1,"shape":"pill","color":"blue"},{"id":"k","text":"Kunden","ring":1,"shape":"pill","color":"blue"},{"id":"s","text":"Support","ring":1,"shape":"pill","color":"blue"},
     {"id":"p","text":"Partner","ring":2,"shape":"pill","color":"teal"},{"id":"i","text":"Investoren","ring":2,"shape":"pill","color":"teal"},{"id":"pr","text":"Presse","ring":2,"shape":"pill","color":"teal"},{"id":"w","text":"Wettbewerb","ring":2,"shape":"pill","color":"teal"},
     {"id":"g","text":"Gesetzgeber","ring":3,"shape":"pill","color":"gray"},{"id":"o","text":"Öffentlichkeit","ring":3,"shape":"pill","color":"gray"}]}
    """#

    static let flow = #"""
    {"title":"Bestellung","layout":"flow","nodes":[
     {"id":"a","text":"Bestellung kommt rein","shape":"pill","color":"blue"},{"id":"b","text":"Ware auf Lager?","shape":"diamond","color":"orange"},
     {"id":"c","text":"Versand vorbereiten"},{"id":"d","text":"Nachbestellen","color":"red"},{"id":"e","text":"Kunde informieren"},{"id":"f","text":"Fertig","shape":"pill","color":"green"}],
     "edges":[{"from":"a","to":"b"},{"from":"b","to":"c","label":"ja"},{"from":"b","to":"d","label":"nein"},{"from":"d","to":"e"},{"from":"c","to":"f"},{"from":"e","to":"f","dashed":true}]}
    """#

    static let steps = #"""
    {"title":"Launch in 5 Schritten","layout":"steps","nodes":[
     {"id":"1","text":"Landingpage bauen","detail":"bis Freitag","color":"blue"},{"id":"2","text":"Warteliste öffnen","color":"blue"},
     {"id":"3","text":"10 Beta-Nutzer einladen","color":"teal"},{"id":"4","text":"Feedback einarbeiten","color":"teal"},{"id":"5","text":"Öffentlicher Start","color":"green"}]}
    """#

    static let dashboard = #"""
    {"title":"Woche 48","layout":"dashboard","nodes":[
     {"id":"t","text":"Woche 48 auf einen Blick","shape":"title"},
     {"id":"m1","text":"Umsatz","value":"12.480 €","trend":"+12 %","color":"green"},{"id":"m2","text":"Neue Kunden","value":"38","trend":"+5","color":"blue"},
     {"id":"m3","text":"Absprung","value":"4,1 %","trend":"-0,8 %","color":"orange"},
     {"id":"c1","text":"Umsatz pro Tag","chart":{"type":"bar","labels":["Mo","Di","Mi","Do","Fr","Sa","So"],"values":[1200,1650,1500,2100,2600,2300,1130]},"color":"blue"},
     {"id":"c2","text":"Kanäle","chart":{"type":"pie","labels":["Instagram","Google","Empfehlung"],"values":[48,31,21]}},
     {"id":"c3","text":"Besucher","chart":{"type":"area","labels":["KW44","KW45","KW46","KW47","KW48"],"values":[820,940,910,1180,1320]},"color":"purple"}]}
    """#

    static func doc(_ json: String) -> BoardDoc { BoardDoc.read(Data(json.utf8))! }
}

extension BoardSamples {
    /// Two lanes side by side, each with a chart (340 wide): the lanes make room for them.
    static let columnsWithCharts = #"""
    {"title":"Kanäle im Vergleich","layout":"columns","groups":[{"id":"ig","title":"Instagram","color":"pink"},{"id":"gm","title":"Google Maps","color":"blue"}],"nodes":[
     {"id":"c1","text":"Reichweite","group":"ig","chart":{"type":"bar","labels":["Jul","Aug","Sep"],"values":[1200,1800,2600]}},
     {"id":"n1","text":"Reels am Abend","group":"ig","shape":"sticky"},
     {"id":"c2","text":"Aufrufe","group":"gm","chart":{"type":"line","labels":["Jul","Aug","Sep"],"values":[400,650,900]}},
     {"id":"n2","text":"Neue Fotos hochladen","group":"gm"}]}
    """#
}
