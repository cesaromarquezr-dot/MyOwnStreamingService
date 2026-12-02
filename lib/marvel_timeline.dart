import 'package:material_ui/material_ui.dart';

import 'app_core.dart';
import 'details.dart';

/// A franchise reference entry. These records are deliberately not inserted
/// into AppController.library: reference titles are not proof of ownership.
enum MarvelTimelineType { movie, show, special }

extension MarvelTimelineTypeLabel on MarvelTimelineType {
  String get label => switch (this) {
        MarvelTimelineType.movie => 'Movie',
        MarvelTimelineType.show => 'TV Show',
        MarvelTimelineType.special => 'Special',
      };
}

class MarvelTimelineEntry {
  final int order;
  final int year;
  final String title;
  final MarvelTimelineType type;

  const MarvelTimelineEntry({
    required this.order,
    required this.year,
    required this.title,
    required this.type,
  });
}

class MarvelTimelineCatalog {
  const MarvelTimelineCatalog._();

  /// The provided 216-entry Marvel screen/film/special release timeline.
  /// Season rows are preserved as supplied and remain show references.
  static const List<MarvelTimelineEntry> entries = <MarvelTimelineEntry>[
    MarvelTimelineEntry(
        order: 1,
        year: 1966,
        title: 'The Marvel Super Heroes – Captain America',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 2,
        year: 1966,
        title: 'The Marvel Super Heroes – The Incredible Hulk',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 3,
        year: 1966,
        title: 'The Marvel Super Heroes – Iron Man',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 4,
        year: 1966,
        title: 'The Marvel Super Heroes – The Mighty Thor',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 5,
        year: 1966,
        title: 'The Marvel Super Heroes – Prince Namor',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 6,
        year: 1967,
        title: 'Fantastic Four',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 7,
        year: 1967,
        title: 'Spider-Man',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 8,
        year: 1978,
        title: 'The New Fantastic Four',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 9,
        year: 1979,
        title: 'Spider-Woman',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 10,
        year: 1979,
        title: 'Fred and Barney Meet the Thing',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 11,
        year: 1981,
        title: 'Spider-Man',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 12,
        year: 1981,
        title: 'Spider-Man and His Amazing Friends – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 13,
        year: 1982,
        title: 'The Incredible Hulk – Animated',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 14,
        year: 1982,
        title: 'Spider-Man and His Amazing Friends – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 15,
        year: 1983,
        title: 'Spider-Man and His Amazing Friends – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 16,
        year: 1986,
        title: 'Howard the Duck',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 17,
        year: 1989,
        title: 'The Punisher',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 18,
        year: 1990,
        title: 'Captain America',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 19,
        year: 1992,
        title: 'X-Men: The Animated Series – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 20,
        year: 1993,
        title: 'X-Men: The Animated Series – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 21,
        year: 1994,
        title: 'Fantastic Four – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 22,
        year: 1994,
        title: 'Iron Man – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 23,
        year: 1994,
        title: 'Spider-Man: The Animated Series – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 24,
        year: 1994,
        title: 'X-Men: The Animated Series – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 25,
        year: 1995,
        title: 'Fantastic Four – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 26,
        year: 1995,
        title: 'Iron Man – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 27,
        year: 1995,
        title: 'Spider-Man: The Animated Series – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 28,
        year: 1995,
        title: 'X-Men: The Animated Series – Season 4',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 29,
        year: 1996,
        title: 'Spider-Man: The Animated Series – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 30,
        year: 1996,
        title: 'X-Men: The Animated Series – Season 5',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 31,
        year: 1997,
        title: 'Spider-Man: The Animated Series – Season 4',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 32, year: 1998, title: 'Blade', type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 33,
        year: 1998,
        title: 'Silver Surfer – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 34,
        year: 1998,
        title: 'Spider-Man: The Animated Series – Season 5',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 35,
        year: 1998,
        title: 'Nick Fury: Agent of S.H.I.E.L.D.',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 36,
        year: 1999,
        title: 'Spider-Man Unlimited – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 37,
        year: 1999,
        title: 'Avengers: United They Stand – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 38, year: 2000, title: 'X-Men', type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 39,
        year: 2000,
        title: 'X-Men: Evolution – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 40,
        year: 2001,
        title: 'X-Men: Evolution – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 41,
        year: 2002,
        title: 'Blade II',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 42,
        year: 2002,
        title: 'Spider-Man',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 43,
        year: 2002,
        title: 'X-Men: Evolution – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 44,
        year: 2003,
        title: 'Daredevil',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 45, year: 2003, title: 'X2', type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 46, year: 2003, title: 'Hulk', type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 47,
        year: 2003,
        title: 'Spider-Man: The New Animated Series – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 48,
        year: 2003,
        title: 'X-Men: Evolution – Season 4',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 49,
        year: 2004,
        title: 'The Punisher',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 50,
        year: 2004,
        title: 'Spider-Man 2',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 51,
        year: 2004,
        title: 'Blade: Trinity',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 52,
        year: 2005,
        title: 'Elektra',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 53,
        year: 2005,
        title: 'Fantastic Four',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 54,
        year: 2006,
        title: 'X-Men: The Last Stand',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 55,
        year: 2006,
        title: 'Ultimate Avengers',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 56,
        year: 2006,
        title: 'Ultimate Avengers 2',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 57,
        year: 2006,
        title: 'Fantastic Four: World\'s Greatest Heroes – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 58,
        year: 2007,
        title: 'Ghost Rider',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 59,
        year: 2007,
        title: 'Fantastic Four: Rise of the Silver Surfer',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 60,
        year: 2007,
        title: 'Spider-Man 3',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 61,
        year: 2007,
        title: 'The Invincible Iron Man',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 62,
        year: 2007,
        title: 'Doctor Strange: The Sorcerer Supreme',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 63,
        year: 2008,
        title: 'Next Avengers: Heroes of Tomorrow',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 64,
        year: 2008,
        title: 'Iron Man',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 65,
        year: 2008,
        title: 'The Incredible Hulk',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 66,
        year: 2008,
        title: 'Punisher: War Zone',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 67,
        year: 2008,
        title: 'The Spectacular Spider-Man – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 68,
        year: 2009,
        title: 'Hulk Vs. Wolverine',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 69,
        year: 2009,
        title: 'Hulk Vs. Thor',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 70,
        year: 2009,
        title: 'Wolverine and the X-Men – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 71,
        year: 2009,
        title: 'Iron Man: Armored Adventures – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 72,
        year: 2009,
        title: 'The Spectacular Spider-Man – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 73,
        year: 2009,
        title: 'X-Men Origins: Wolverine',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 74,
        year: 2009,
        title: 'The Super Hero Squad Show – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 75,
        year: 2010,
        title: 'Iron Man 2',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 76,
        year: 2010,
        title: 'Planet Hulk',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 77,
        year: 2010,
        title: 'The Avengers: Earth\'s Mightiest Heroes – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 78,
        year: 2010,
        title: 'The Super Hero Squad Show – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 79,
        year: 2010,
        title: 'Marvel Anime: Iron Man',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 80, year: 2011, title: 'Thor', type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 81,
        year: 2011,
        title: 'Thor: Tales of Asgard',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 82,
        year: 2011,
        title: 'Iron Man: Armored Adventures – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 83,
        year: 2011,
        title: 'X-Men: First Class',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 84,
        year: 2011,
        title: 'Captain America: The First Avenger',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 85,
        year: 2011,
        title: 'Marvel Anime: Wolverine',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 86,
        year: 2011,
        title: 'Marvel Anime: X-Men',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 87,
        year: 2011,
        title: 'Marvel Anime: Blade',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 88,
        year: 2012,
        title: 'Ghost Rider: Spirit of Vengeance',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 89,
        year: 2012,
        title: 'The Avengers',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 90,
        year: 2012,
        title: 'The Avengers: Earth\'s Mightiest Heroes – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 91,
        year: 2012,
        title: 'The Amazing Spider-Man',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 92,
        year: 2013,
        title: 'Iron Man 3',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 93,
        year: 2013,
        title: 'Iron Man: Rise of Technovore',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 94,
        year: 2013,
        title: 'Iron Man & Hulk: Heroes United',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 95,
        year: 2013,
        title: 'The Wolverine',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 96,
        year: 2013,
        title: 'Thor: The Dark World',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 97,
        year: 2013,
        title: 'Agents of S.H.I.E.L.D. – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 98,
        year: 2013,
        title: 'LEGO Marvel Super Heroes: Maximum Overload',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 99,
        year: 2014,
        title: 'Captain America: The Winter Soldier',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 100,
        year: 2014,
        title: 'The Amazing Spider-Man 2',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 101,
        year: 2014,
        title: 'Guardians of the Galaxy',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 102,
        year: 2014,
        title: 'Avengers Confidential: Black Widow & Punisher',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 103,
        year: 2014,
        title: 'Iron Man & Captain America: Heroes United',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 104,
        year: 2014,
        title: 'Marvel Disk Wars: The Avengers',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 105,
        year: 2014,
        title: 'Agents of S.H.I.E.L.D. – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 106,
        year: 2015,
        title: 'Avengers: Age of Ultron',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 107,
        year: 2015,
        title: 'Ant-Man',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 108,
        year: 2015,
        title: 'LEGO Marvel Super Heroes: Avengers Reassembled',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 109,
        year: 2015,
        title: 'Daredevil – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 110,
        year: 2015,
        title: 'Jessica Jones – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 111,
        year: 2015,
        title: 'Agents of S.H.I.E.L.D. – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 112,
        year: 2015,
        title: 'Marvel Super Hero Adventures: Frost Fight!',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 113,
        year: 2016,
        title: 'Deadpool',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 114,
        year: 2016,
        title: 'Captain America: Civil War',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 115,
        year: 2016,
        title: 'X-Men: Apocalypse',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 116,
        year: 2016,
        title: 'Doctor Strange',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 117,
        year: 2016,
        title: 'Hulk: Where Monsters Dwell',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 118,
        year: 2016,
        title: 'Luke Cage – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 119,
        year: 2016,
        title: 'Daredevil – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 120,
        year: 2016,
        title: 'Agents of S.H.I.E.L.D. – Season 4',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 121, year: 2017, title: 'Logan', type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 122,
        year: 2017,
        title: 'Guardians of the Galaxy Vol. 2',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 123,
        year: 2017,
        title: 'Spider-Man: Homecoming',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 124,
        year: 2017,
        title: 'Thor: Ragnarok',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 125,
        year: 2017,
        title:
            'LEGO Marvel Super Heroes: Guardians of the Galaxy – The Thanos Threat',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 126,
        year: 2017,
        title: 'The Defenders',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 127,
        year: 2017,
        title: 'The Punisher – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 128,
        year: 2017,
        title: 'Inhumans',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 129,
        year: 2017,
        title: 'Runaways – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 130,
        year: 2017,
        title: 'Agents of S.H.I.E.L.D. – Season 5',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 131,
        year: 2018,
        title: 'Black Panther',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 132,
        year: 2018,
        title: 'Avengers: Infinity War',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 133,
        year: 2018,
        title: 'Ant-Man and the Wasp',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 134,
        year: 2018,
        title: 'Deadpool 2',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 135,
        year: 2018,
        title: 'Spider-Man: Into the Spider-Verse',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 136,
        year: 2018,
        title: 'LEGO Marvel Super Heroes: Black Panther – Trouble in Wakanda',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 137,
        year: 2018,
        title: 'Marvel Rising: Secret Warriors',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 138,
        year: 2018,
        title: 'Cloak & Dagger – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 139,
        year: 2018,
        title: 'Iron Fist – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 140,
        year: 2018,
        title: 'Daredevil – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 141,
        year: 2018,
        title: 'Jessica Jones – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 142,
        year: 2019,
        title: 'Captain Marvel',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 143,
        year: 2019,
        title: 'Avengers: Endgame',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 144,
        year: 2019,
        title: 'Spider-Man: Far From Home',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 145,
        year: 2019,
        title: 'Dark Phoenix',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 146,
        year: 2019,
        title: 'LEGO Marvel Spider-Man: Vexed by Venom',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 147,
        year: 2019,
        title: 'Marvel Rising: Chasing Ghosts',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 148,
        year: 2019,
        title: 'Marvel Rising: Heart of Iron',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 149,
        year: 2019,
        title: 'Runaways – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 150,
        year: 2019,
        title: 'Runaways – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 151,
        year: 2019,
        title: 'The Punisher – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 152,
        year: 2019,
        title: 'Jessica Jones – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 153,
        year: 2019,
        title: 'Agents of S.H.I.E.L.D. – Season 6',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 154,
        year: 2020,
        title: 'The New Mutants',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 155,
        year: 2020,
        title: 'LEGO Marvel Avengers: Climate Conundrum',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 156,
        year: 2020,
        title: 'Marvel Super Hero Adventures',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 157,
        year: 2020,
        title: 'Agents of S.H.I.E.L.D. – Season 7',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 158,
        year: 2021,
        title: 'WandaVision',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 159,
        year: 2021,
        title: 'The Falcon and the Winter Soldier',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 160,
        year: 2021,
        title: 'Loki – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 161,
        year: 2021,
        title: 'Black Widow',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 162,
        year: 2021,
        title: 'What If...? – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 163,
        year: 2021,
        title: 'Shang-Chi and the Legend of the Ten Rings',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 164,
        year: 2021,
        title: 'Eternals',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 165,
        year: 2021,
        title: 'Hawkeye – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 166,
        year: 2021,
        title: 'Spider-Man: No Way Home',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 167,
        year: 2021,
        title: 'LEGO Marvel Avengers: Loki in Training',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 168,
        year: 2021,
        title: 'Marvel\'s Spidey and His Amazing Friends – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 169,
        year: 2021,
        title: 'Marvel\'s M.O.D.O.K.',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 170,
        year: 2021,
        title: 'Hit-Monkey – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 171,
        year: 2022,
        title: 'Moon Knight',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 172,
        year: 2022,
        title: 'Doctor Strange in the Multiverse of Madness',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 173,
        year: 2022,
        title: 'Ms. Marvel',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 174,
        year: 2022,
        title: 'Thor: Love and Thunder',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 175,
        year: 2022,
        title: 'Black Panther: Wakanda Forever',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 176,
        year: 2022,
        title: 'LEGO Marvel Avengers: Time Twisted',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 177,
        year: 2022,
        title: 'I Am Groot – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 178,
        year: 2022,
        title: 'Werewolf by Night',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 179,
        year: 2022,
        title: 'The Guardians of the Galaxy Holiday Special',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 180,
        year: 2022,
        title: 'Marvel\'s Spidey and His Amazing Friends – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 181,
        year: 2023,
        title: 'Ant-Man and the Wasp: Quantumania',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 182,
        year: 2023,
        title: 'Guardians of the Galaxy Vol. 3',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 183,
        year: 2023,
        title: 'The Marvels',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 184,
        year: 2023,
        title: 'Loki – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 185,
        year: 2023,
        title: 'I Am Groot – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 186,
        year: 2023,
        title: 'Marvel\'s Moon Girl and Devil Dinosaur – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 187,
        year: 2023,
        title: 'Marvel\'s Spidey and His Amazing Friends – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 188,
        year: 2023,
        title: 'LEGO Marvel Avengers: Code Red',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 189, year: 2024, title: 'Echo', type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 190,
        year: 2024,
        title: 'X-Men \'97 – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 191,
        year: 2024,
        title: 'Deadpool & Wolverine',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 192,
        year: 2024,
        title: 'Agatha All Along',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 193,
        year: 2024,
        title: 'What If...? – Season 3',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 194,
        year: 2024,
        title: 'Marvel\'s Moon Girl and Devil Dinosaur – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 195,
        year: 2024,
        title: 'Marvel\'s Spidey and His Amazing Friends – Season 4',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 196,
        year: 2024,
        title: 'Hit-Monkey – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 197,
        year: 2024,
        title: 'LEGO Marvel Avengers: Mission Demolition',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 198,
        year: 2025,
        title: 'Captain America: Brave New World',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 199,
        year: 2025,
        title: 'Daredevil: Born Again – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 200,
        year: 2025,
        title: 'Ironheart',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 201,
        year: 2025,
        title: 'The Fantastic Four: First Steps',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 202,
        year: 2025,
        title: 'Thunderbolts*',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 203,
        year: 2025,
        title: 'Eyes of Wakanda',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 204,
        year: 2025,
        title: 'Marvel Zombies',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 205,
        year: 2025,
        title: 'Marvel\'s Iron Man and His Awesome Friends – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 206,
        year: 2025,
        title: 'LEGO Marvel Avengers: Strange Tails',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 207,
        year: 2025,
        title: 'Spidey and Iron Man: Avengers Team-Up!',
        type: MarvelTimelineType.special),
    MarvelTimelineEntry(
        order: 208,
        year: 2026,
        title: 'Wonder Man – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 209,
        year: 2026,
        title: 'Daredevil: Born Again – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 210,
        year: 2026,
        title: 'The Punisher: One Last Kill',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 211,
        year: 2026,
        title: 'Spider-Noir – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 212,
        year: 2026,
        title: 'X-Men \'97 – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 213,
        year: 2026,
        title: 'Spider-Man: Brand New Day',
        type: MarvelTimelineType.movie),
    MarvelTimelineEntry(
        order: 214,
        year: 2026,
        title: 'VisionQuest – Season 1',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 216,
        year: 2027,
        title: 'Your Friendly Neighborhood Spider-Man – Season 2',
        type: MarvelTimelineType.show),
    MarvelTimelineEntry(
        order: 215,
        year: 2026,
        title: 'Avengers: Doomsday',
        type: MarvelTimelineType.movie),
  ];

  static List<MarvelTimelineEntry> filter({
    String query = '',
    String type = 'All',
    int? year,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    return entries.where((entry) {
      final typeMatches = type == 'All' || entry.type.label == type;
      final yearMatches = year == null || entry.year == year;
      final queryMatches = normalizedQuery.isEmpty ||
          entry.title.toLowerCase().contains(normalizedQuery) ||
          entry.year.toString().contains(normalizedQuery) ||
          entry.type.label.toLowerCase().contains(normalizedQuery);
      return typeMatches && yearMatches && queryMatches;
    }).toList(growable: false);
  }

  static List<MarvelTimelineEntry> sort(
    Iterable<MarvelTimelineEntry> source,
    MarvelTimelineSort sort,
  ) {
    final result = source.toList(growable: true);
    result.sort((a, b) {
      switch (sort) {
        case MarvelTimelineSort.releaseOrder:
          return a.order.compareTo(b.order);
        case MarvelTimelineSort.yearNewest:
          final year = b.year.compareTo(a.year);
          return year == 0 ? a.order.compareTo(b.order) : year;
        case MarvelTimelineSort.titleAZ:
          final title = a.title.toLowerCase().compareTo(b.title.toLowerCase());
          return title == 0 ? a.order.compareTo(b.order) : title;
        case MarvelTimelineSort.titleZA:
          final title = b.title.toLowerCase().compareTo(a.title.toLowerCase());
          return title == 0 ? a.order.compareTo(b.order) : title;
      }
    });
    return result;
  }

  static List<int> get years =>
      entries.map((entry) => entry.year).toSet().toList()..sort();

  static int countOf(MarvelTimelineType type) =>
      entries.where((entry) => entry.type == type).length;

  /// Builds local-only preview records from the curated Marvel timeline.
  /// These are deliberately tagged as demo previews, never given playback URLs,
  /// and are filtered out of All Owned Media and ownership matching.
  static List<MediaItem> buildDemoPreviewMedia() => entries.map((entry) {
        final mediaType = switch (entry.type) {
          MarvelTimelineType.movie => 'movie',
          MarvelTimelineType.show => 'tvShow',
          MarvelTimelineType.special => 'special',
        };
        final order = entry.order.toString().padLeft(3, '0');
        return MediaItem(
          id: 'demo-marvel-timeline-$order',
          title: entry.title,
          type: mediaType,
          description:
              'Marvel catalog example released in ${entry.year}. This is a '
              'local demo seed for browsing, search, and metadata previews '
              'only. It is not owned media and has no playable file or stream.',
          releaseYear: entry.year,
          seriesStartYear:
              entry.type == MarvelTimelineType.show ? entry.year : null,
          genres: const <String>['Superhero'],
          tags: const <String>[
            'demo-preview',
            'preview-only',
            'not-playable',
            'catalog-example',
            'marvel',
            'marvel-timeline',
            'reference-only',
          ],
          addedSource: 'demo-preview',
        );
      }).toList(growable: false);

  /// Adds missing Marvel demo records to the app's existing local preview
  /// catalog. Stable IDs make this safe to call on every Home initialization.
  /// Existing real/imported media is never replaced or modified.
  static int seedDemoPreviewMedia(AppController controller) {
    final existingIds = controller.library.map((media) => media.id).toSet();
    final additions = buildDemoPreviewMedia()
        .where((media) => !existingIds.contains(media.id))
        .toList(growable: false);
    if (additions.isEmpty) return 0;

    controller.library.addAll(additions);
    // Callers own the UI lifecycle and refresh their state after seeding.
    // AppController is not a ChangeNotifier, so this catalog must not invoke
    // protected/test-only ChangeNotifier APIs on it.
    return additions.length;
  }
}

enum MarvelTimelineSort { releaseOrder, yearNewest, titleAZ, titleZA }

extension MarvelTimelineSortLabel on MarvelTimelineSort {
  String get label => switch (this) {
        MarvelTimelineSort.releaseOrder => 'Provided release order',
        MarvelTimelineSort.yearNewest => 'Year: newest first',
        MarvelTimelineSort.titleAZ => 'Title: A–Z',
        MarvelTimelineSort.titleZA => 'Title: Z–A',
      };
}

class MarvelTimelineScreen extends StatefulWidget {
  const MarvelTimelineScreen({super.key});

  @override
  State<MarvelTimelineScreen> createState() => _MarvelTimelineScreenState();
}

class _MarvelTimelineScreenState extends State<MarvelTimelineScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _typeFilter = 'All';
  int? _yearFilter;
  MarvelTimelineSort _sort = MarvelTimelineSort.releaseOrder;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppController.instance;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final filtered = MarvelTimelineCatalog.filter(
          query: _query,
          type: _typeFilter,
          year: _yearFilter,
        );
        final visible = MarvelTimelineCatalog.sort(filtered, _sort);
        final ownedCount = visible
            .where((entry) => _ownedMatch(entry, controller) != null)
            .length;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Marvel Timeline'),
            actions: [
              IconButton(
                tooltip: 'Reset filters',
                onPressed: _resetFilters,
                icon: const Icon(Icons.filter_alt_off_rounded),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Marvel movies, shows and special presentations',
                      style:
                          TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'The full timeline is also seeded into the local demo-preview catalog '
                      'for browsing and search. Preview records are never treated as owned '
                      'or playable; real imported matches are identified separately.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _countPill(
                            'Total', MarvelTimelineCatalog.entries.length),
                        const SizedBox(width: 7),
                        _countPill(
                            'Movies',
                            MarvelTimelineCatalog.countOf(
                                MarvelTimelineType.movie)),
                        const SizedBox(width: 7),
                        _countPill(
                            'Shows',
                            MarvelTimelineCatalog.countOf(
                                MarvelTimelineType.show)),
                        const SizedBox(width: 7),
                        _countPill(
                            'Specials',
                            MarvelTimelineCatalog.countOf(
                                MarvelTimelineType.special)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded),
                        hintText: 'Search Marvel titles or release years',
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final type in const [
                            'All',
                            'Movie',
                            'TV Show',
                            'Special'
                          ]) ...[
                            ChoiceChip(
                              label: Text(type == 'Movie'
                                  ? 'Movies'
                                  : type == 'TV Show'
                                      ? 'Shows'
                                      : type == 'Special'
                                          ? 'Specials'
                                          : type),
                              selected: _typeFilter == type,
                              onSelected: (_) =>
                                  setState(() => _typeFilter = type),
                            ),
                            const SizedBox(width: 7),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue:
                                _yearFilter?.toString() ?? 'All years',
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Release year',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: <DropdownMenuItem<String>>[
                              const DropdownMenuItem<String>(
                                value: 'All years',
                                child: Text('All years'),
                              ),
                              for (final year in MarvelTimelineCatalog.years)
                                DropdownMenuItem<String>(
                                  value: '$year',
                                  child: Text('$year'),
                                ),
                            ],
                            onChanged: (value) => setState(
                              () => _yearFilter = int.tryParse(value ?? ''),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: DropdownButtonFormField<MarvelTimelineSort>(
                            initialValue: _sort,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Sort by',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: MarvelTimelineSort.values
                                .map((value) => DropdownMenuItem(
                                      value: value,
                                      child: Text(value.label,
                                          overflow: TextOverflow.ellipsis),
                                    ))
                                .toList(growable: false),
                            onChanged: (value) {
                              if (value != null) setState(() => _sort = value);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('${visible.length} results',
                            style: Theme.of(context).textTheme.bodySmall),
                        const Spacer(),
                        Text(
                            '$ownedCount match${ownedCount == 1 ? '' : 'es'} in this profile',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: visible.isEmpty
                    ? const Center(
                        child: Text('No Marvel titles match these filters.'))
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                        itemCount: visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final entry = visible[index];
                          final owned = _ownedMatch(entry, controller);
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text('${entry.order}',
                                    style: const TextStyle(fontSize: 12)),
                              ),
                              title: Text(entry.title,
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Wrap(
                                  spacing: 7,
                                  runSpacing: 5,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text('${entry.year}'),
                                    _typeTag(entry.type),
                                    _ownershipTag(owned != null),
                                  ],
                                ),
                              ),
                              trailing: owned == null
                                  ? const Icon(Icons.bookmark_border_rounded)
                                  : IconButton(
                                      tooltip: 'Open owned title',
                                      icon:
                                          const Icon(Icons.open_in_new_rounded),
                                      onPressed: () => _openOwned(owned),
                                    ),
                              onTap: () {
                                if (owned != null) {
                                  _openOwned(owned);
                                } else {
                                  _showReferenceInfo(entry);
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _countPill(String label, int count) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              Text('$count',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(label,
                  style: const TextStyle(fontSize: 10),
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );

  Widget _typeTag(MarvelTimelineType type) => _smallTag(type.label);

  Widget _ownershipTag(bool owned) =>
      _smallTag(owned ? 'Owned' : 'Reference only',
          color: owned ? Colors.green : null);

  Widget _smallTag(String label, {Color? color}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: (color ?? Theme.of(context).colorScheme.secondary)
              .withValues(alpha: .13),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(fontSize: 10, color: color)),
      );

  MediaItem? _ownedMatch(MarvelTimelineEntry entry, AppController controller) {
    final profile = controller.currentProfile;
    final isSeasonRow = RegExp(
      r'\s+[–—-]\s+Season\s+\d+\s*$',
      caseSensitive: false,
    ).hasMatch(entry.title);
    final expectedTitle = _normalizeTitle(_withoutSeasonSuffix(entry.title));
    final typeToken = entry.type.name;
    for (final media in controller.library) {
      if (!media.isAccessibleTo(profile)) continue;
      if (_referenceOnlySources
          .contains(media.addedSource.trim().toLowerCase())) {
        continue;
      }
      if (!_typeMatches(typeToken, media)) continue;
      final titleCandidates = <String>{
        _normalizeTitle(_withoutSeasonSuffix(media.title)),
        _normalizeTitle(_withoutSeasonSuffix(media.originalTitle ?? '')),
        _normalizeTitle(_withoutSeasonSuffix(media.canonicalTitle ?? '')),
      }..remove('');
      if (!titleCandidates.contains(expectedTitle)) continue;
      final mediaYear = media.releaseYear ??
          media.seriesStartYear ??
          media.editionReleaseYear;
      // A season row may legitimately carry a later year than the parent
      // series' first-release year, so don't reject an exact series match.
      if (mediaYear != null &&
          mediaYear != entry.year &&
          !(isSeasonRow && media.isSeries)) {
        continue;
      }
      return media;
    }
    return null;
  }

  bool _typeMatches(String expected, MediaItem media) {
    final type = media.type.toLowerCase();
    return switch (expected) {
      'movie' => type.contains('movie') || type.contains('film'),
      'show' => media.isSeries ||
          type.contains('show') ||
          type.contains('series') ||
          type == 'tv',
      'special' => type.contains('special') ||
          type.contains('presentation') ||
          type.contains('event'),
      _ => false,
    };
  }

  String _withoutSeasonSuffix(String title) => title.replaceFirst(
        RegExp(r'\s+[–—-]\s+Season\s+\d+\s*$', caseSensitive: false),
        '',
      );

  String _normalizeTitle(String value) => value
      .toLowerCase()
      .replaceAll('&', 'and')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  static const Set<String> _referenceOnlySources = <String>{
    'demo-preview',
    'preview-only',
    'not-playable',
    'catalog-example',
    'music-artist-example',
  };

  void _openOwned(MediaItem media) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MediaDetailsScreen(media: media),
    ));
  }

  void _showReferenceInfo(MarvelTimelineEntry entry) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(entry.title),
        content: Text(
          '${entry.year} · ${entry.type.label}\n\n'
          'This is a reference timeline entry. It is not currently matched '
          'to an owned title in this profile and has not been added to the library.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close')),
        ],
      ),
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _typeFilter = 'All';
      _yearFilter = null;
      _sort = MarvelTimelineSort.releaseOrder;
    });
  }
}
