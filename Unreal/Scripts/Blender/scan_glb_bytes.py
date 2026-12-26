import sys

p = sys.argv[1]
data = open(p, 'rb').read()
print('len', len(data))
print('Icosphere occurrences', data.lower().count(b'icosphere'))