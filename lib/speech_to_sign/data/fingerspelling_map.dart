/// Maps A–Z to their ASL fingerspelling GIF URLs from Lifeprint (ASLU).
/// Source: https://www.lifeprint.com — Dr. Bill Vicars, used for education.
const Map<String, String> fingerspellingGifUrls = {
  'a': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/a.gif',
  'b': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/b.gif',
  'c': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/c.gif',
  'd': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/d.gif',
  'e': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/e.gif',
  'f': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/f.gif',
  'g': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/g.gif',
  'h': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/h.gif',
  'i': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/i.gif',
  'j': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/j.gif',
  'k': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/k.gif',
  'l': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/l.gif',
  'm': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/m.gif',
  'n': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/n.gif',
  'o': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/o.gif',
  'p': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/p.gif',
  'q': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/q.gif',
  'r': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/r.gif',
  's': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/s.gif',
  't': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/t.gif',
  'u': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/u.gif',
  'v': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/v.gif',
  'w': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/w.gif',
  'x': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/x.gif',
  'y': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/y.gif',
  'z': 'https://www.lifeprint.com/asl101/fingerspelling/abc-gifs/z.gif',
};

String? fingerspellingUrl(String letter) =>
    fingerspellingGifUrls[letter.toLowerCase()];
