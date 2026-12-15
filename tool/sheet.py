"""Contact sheet for reviewing art: sheet.py out.png cell file..."""
import sys
from PIL import Image
out, cell, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
n = max(1, 1500 // cell); rows = (len(files) + n - 1) // n
s = Image.new('RGB', (n * cell, rows * cell), '#fbe9c6')
for i, f in enumerate(files):
    im = Image.open(f).convert('RGBA'); im.thumbnail((cell - 6, cell - 6))
    s.paste(im, ((i % n) * cell + 3, (i // n) * cell + 3), im)
s.save(out)
