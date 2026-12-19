extends RefCounted
## The real commute, from Eagle Street in Collingwood Park to Newstead Park.
##
## Map data (c) OpenStreetMap contributors, https://www.openstreetmap.org/copyright
## This file is a database derived from OpenStreetMap and is available under the
## Open Database License (ODbL) 1.0, https://opendatacommons.org/licenses/odbl/1-0/
## It is not covered by the CC0 dedication of the rest of the project.
##
## The 34.6 km drive is compressed to 7.5 km: suburban streets by about four,
## motorways by about six and the inner city hardly at all. Motorway distance is
## shared out by how much the road turns, so straights shrink more than curves.

## Compass heading in degrees of each 25 m section, clockwise from north.
const HEADINGS := [
	112.0, 112.0, 112.0, 112.0, 110.0, 106.0, 102.0, 100.0, 100.0, 100.0, 100.0, 100.0,
	77.3, 31.8, 9.0, 9.0, 9.0, 15.1, 27.4, 39.6, 51.9, 58.0, 58.0, 58.0,
	58.0, 58.0, 58.0, 51.9, 39.6, 27.4, 15.1, 9.0, 17.7, 35.0, 52.3, 61.0,
	44.7, 12.0, -20.7, -37.0, -11.5, 39.5, 65.0, 65.0, 65.0, 65.0, 65.0, 65.0,
	65.0, 68.0, 71.0, 74.0, 77.0, 80.0, 83.0, 86.0, 89.0, 92.0, 95.0, 98.0,
	101.0, 104.0, 107.0, 108.7, 109.5, 110.8, 111.1, 110.2, 109.2, 108.2, 107.3, 106.5,
	105.6, 104.9, 104.0, 103.1, 102.4, 101.4, 100.5, 99.4, 96.4, 93.4, 90.4, 87.4,
	84.4, 81.4, 78.4, 75.4, 72.4, 69.4, 66.4, 63.4, 60.4, 57.4, 54.4, 51.4,
	50.7, 50.7, 50.7, 49.3, 46.3, 43.3, 40.3, 38.1, 35.1, 32.1, 29.1, 26.1,
	23.1, 20.1, 17.1, 14.1, 11.1, 8.1, 7.1, 7.1, 7.1, 7.1, 7.1, 7.1,
	7.1, 9.9, 10.8, 13.8, 16.8, 19.8, 19.8, 19.8, 18.1, 15.1, 12.1, 9.1,
	8.1, 8.1, 8.9, 11.4, 13.0, 14.7, 16.3, 17.9, 19.5, 22.5, 25.5, 28.5,
	31.5, 31.5, 31.5, 31.5, 31.5, 28.5, 26.2, 26.2, 26.2, 23.2, 20.2, 17.2,
	16.3, 16.3, 16.3, 17.8, 20.8, 23.3, 20.5, 20.5, 20.5, 20.5, 20.5, 23.5,
	26.5, 29.5, 32.5, 35.5, 38.5, 41.5, 44.5, 47.5, 47.9, 48.1, 49.7, 51.2,
	52.3, 52.8, 51.2, 49.1, 48.6, 51.4, 54.3, 57.3, 60.2, 63.2, 66.2, 69.2,
	72.2, 75.2, 78.2, 81.2, 82.0, 82.0, 81.3, 78.3, 75.3, 72.3, 69.3, 66.3,
	63.3, 60.3, 57.3, 54.3, 51.3, 48.3, 46.4, 46.4, 46.4, 48.3, 51.3, 54.3,
	56.9, 55.0, 53.0, 50.6, 48.0, 45.1, 42.3, 40.9, 38.4, 36.3, 34.3, 35.9,
	38.1, 40.8, 42.5, 45.5, 47.7, 50.7, 52.8, 55.8, 57.2, 59.6, 61.8, 60.6,
	58.5, 55.5, 53.8, 51.0, 48.2, 45.7, 43.5, 41.0, 38.0, 35.0, 32.0, 29.0,
	29.0, 29.0, 29.0, 29.0, 29.0, 29.0, 54.0, 104.0, 129.0, 129.0, 143.5, 172.5,
	187.0, 187.0, 187.0, 187.0, 187.0, 187.0, 187.0, 187.0, 187.0, 187.0, 177.0, 157.0,
	147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 147.0, 127.3,
	88.0, 48.7, 29.0, 29.0, 29.0, 29.0, 29.0, 29.0, 29.0, 29.0, 29.0, 29.0
]

## Street corners, outbound. Angles are in degrees, positive to the left. Each
## names the road joined when riding to work and when riding home.
const TURNS := [
	{"start": 300.0, "length": 50.0, "angle": 91.0, "signal": true, "to_work": "Collingwood Drive", "to_home": "Eagle Street"},
	{"start": 900.0, "length": 75.0, "angle": 98.0, "signal": true, "to_work": "Mine Street", "to_home": "Collingwood Drive"},
	{"start": 1000.0, "length": 50.0, "angle": -102.0, "signal": true, "to_work": "Francis Street", "to_home": "Mine Street"},
	{"start": 6450.0, "length": 50.0, "angle": -100.0, "signal": true, "to_work": "Allison Street", "to_home": "Inner City Bypass"},
	{"start": 6550.0, "length": 50.0, "angle": -58.0, "signal": false, "to_work": "Thompson Street", "to_home": "Allison Street"},
	{"start": 6850.0, "length": 50.0, "angle": 40.0, "signal": false, "to_work": "Edmondstone Road", "to_home": "Thompson Street"},
	{"start": 7175.0, "length": 75.0, "angle": 118.0, "signal": true, "to_work": "Breakfast Creek Road", "to_home": "Edmondstone Road"}
]

## Where each road and speed limit begins, outbound.
const ROADS := [
	{"start": 0.0, "name": "Eagle Street", "limit": 60},
	{"start": 325.0, "name": "Collingwood Drive", "limit": 60},
	{"start": 950.0, "name": "Mine Street", "limit": 60},
	{"start": 1025.0, "name": "Francis Street", "limit": 60},
	{"start": 1200.0, "name": "Ipswich Motorway", "limit": 100},
	{"start": 2700.0, "name": "Centenary Motorway", "limit": 100},
	{"start": 3325.0, "name": "Centenary Motorway", "limit": 80},
	{"start": 3775.0, "name": "Western Freeway", "limit": 90},
	{"start": 4350.0, "name": "Legacy Way", "limit": 80},
	{"start": 5025.0, "name": "Inner City Bypass", "limit": 70},
	{"start": 6300.0, "name": "Inner City Bypass", "limit": 60},
	{"start": 6475.0, "name": "Allison Street", "limit": 50},
	{"start": 6575.0, "name": "Thompson Street", "limit": 50},
	{"start": 6875.0, "name": "Edmondstone Road", "limit": 50},
	{"start": 7225.0, "name": "Breakfast Creek Road", "limit": 60}
]

## Motorway exits, with the places signposted.
const EXITS := [
	{"at": 2000.0, "to": "Goodna"},
	{"at": 2900.0, "to": "Sumner Park\nJindalee"},
	{"at": 3950.0, "to": "Indooroopilly"},
	{"at": 5400.0, "to": "Herston"}
]

## Signs showing where you are, at the roadside in both directions.
const PLACES := [
	{"at": 475.0, "name": "Collingwood Park"},
	{"at": 1000.0, "name": "Redbank"},
	{"at": 1650.0, "name": "Goodna"},
	{"at": 2500.0, "name": "Wacol"},
	{"at": 3350.0, "name": "Brisbane River"},
	{"at": 3550.0, "name": "Kenmore"},
	{"at": 4400.0, "name": "Toowong"},
	{"at": 5000.0, "name": "Kelvin Grove"},
	{"at": 5850.0, "name": "Bowen Hills"},
	{"at": 7275.0, "name": "Newstead"}
]

const BRIDGE := Vector2(3375.0, 3525.0)
const TUNNEL := Vector2(4425.0, 4975.0)
## O'Connell Family Park, beside the start of the ride.
const START_PARK := Vector2(50.0, 125.0)
## Newstead Park lies between the end of the ride and the river.
const END_PARK := Vector2(7325.0, 7500.0)
