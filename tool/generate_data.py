"""Authors recipes, ingredients, customers, 100 restaurant days and 12 challenges as static JSON.

The output is committed and is what ships; LevelValidator checks it again at load and in tests."""
import json, math, os, random
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'data')


def dump(path, obj):
    p = os.path.join(OUT, path); os.makedirs(os.path.dirname(p), exist_ok=True)
    json.dump(obj, open(p, 'w'), indent=1, ensure_ascii=False)


S = lambda t, **k: dict(type=t, **k)
chop = lambda n: S('chop', work=n)
add = lambda *i: S('add', work=len(i), items=list(i))
ING = []


def ing(id, name, cat, unlock, cost, station, out, pattern, *steps):
    ING.append(dict(id=id, name=name, category=cat, unlockLevel=unlock, restockCost=cost,
                    prep=dict(station=station, rawCost=1, outputQuantity=out, cutPattern=pattern, steps=list(steps))))


ing('tomato', 'Tomato', 'vegetable', 4, 3, 'vegetable', 10, 'slice', chop(5))
ing('basil', 'Basil', 'vegetable', 4, 3, 'vegetable', 12, 'pluck', chop(4))
ing('mushroom', 'Mushroom', 'vegetable', 13, 3, 'vegetable', 10, 'slice', chop(5))
ing('onion', 'Onion', 'vegetable', 16, 3, 'vegetable', 10, 'ring', chop(6))
ing('capsicum', 'Capsicum', 'vegetable', 21, 3, 'vegetable', 10, 'slice', chop(6))
ing('olive', 'Olives', 'vegetable', 23, 4, 'vegetable', 12, 'ring', chop(5))
ing('corn', 'Corn', 'vegetable', 26, 3, 'vegetable', 12, 'strip', chop(4))
ing('pineapple', 'Pineapple', 'vegetable', 32, 4, 'vegetable', 12, 'dice', chop(7))
ing('spinach', 'Spinach', 'vegetable', 38, 3, 'vegetable', 12, 'pluck', chop(4))
ing('jalapeno', 'Jalapeño', 'vegetable', 52, 4, 'vegetable', 10, 'ring', chop(6))
ing('pepperoni', 'Pepperoni', 'meat', 11, 4, 'meat', 12, 'slice', chop(6))
ing('ham', 'Ham', 'meat', 29, 4, 'meat', 10, 'dice', chop(6))
ing('chicken', 'Chicken', 'meat', 47, 5, 'meat', 10, 'dice', S('cook', durationMs=7000), chop(5))
ing('bacon', 'Bacon', 'meat', 55, 5, 'meat', 10, 'strip', S('cook', durationMs=6000), chop(4))
ing('sausage', 'Sausage', 'meat', 61, 5, 'meat', 10, 'dice', S('cook', durationMs=6000), chop(5))
ing('shrimp', 'Shrimp', 'seafood', 71, 6, 'meat', 8, 'none', S('drain', durationMs=4000), S('cook', durationMs=5000))
for i, n, u, c in (('mozzarella', 'Mozzarella', 1, 4), ('cheddar', 'Cheddar', 44, 5), ('parmesan', 'Parmesan', 58, 5), ('blue_cheese', 'Blue Cheese', 67, 6)):
    ing(i, n, 'cheese', u, c, 'cheese', 10, 'shred', S('grate', work=6))
ing('tomato_sauce', 'Tomato Sauce', 'sauce', 1, 5, 'sauce', 4, 'none', add('tomato', 'garlic', 'basil'), S('stir', work=4), S('simmer', durationMs=7000))
ing('pesto', 'Pesto', 'sauce', 36, 6, 'sauce', 4, 'none', add('basil', 'garlic', 'oil'), S('stir', work=6))
ing('white_sauce', 'White Sauce', 'sauce', 41, 6, 'sauce', 4, 'none', add('butter', 'milk', 'garlic'), S('stir', work=5), S('simmer', durationMs=6000))
ing('bbq', 'BBQ Sauce', 'sauce', 48, 6, 'sauce', 4, 'none', add('tomato', 'honey'), S('stir', work=4), add('spice'), S('simmer', durationMs=8000))
ing('dough', 'Dough', 'dough', 1, 3, 'dough', 1, 'none', S('roll', work=1))
BY = {i['id']: i for i in ING}

REC = []


def rec(id, name, unlock, sauce, tops, cheese='mozzarella', signature=0):
    REC.append(dict(id=id, name=name, unlockLevel=unlock, sauce=sauce, cheese=cheese, size='medium', crust='regular', bake='perfect', sliceCount=6,
                    signature=signature, toppings=[dict(id=k, count=v, half='whole') for k, v in tops.items()]))


T = 'tomato_sauce'
rec('classic_cheese', 'Classic Cheese', 1, T, {})
rec('margherita', 'Margherita', 4, T, dict(tomato=4, basil=3))
rec('pepperoni', 'Pepperoni', 11, T, dict(pepperoni=6))
rec('mushroom', 'Mushroom', 13, T, dict(mushroom=6))
rec('pepperoni_mushroom', 'Pepperoni & Mushroom', 14, T, dict(pepperoni=4, mushroom=4))
rec('onion_lover', 'Onion Lover', 16, T, dict(onion=5, basil=2))
rec('cottage_garden', 'Cottage Garden', 17, T, dict(mushroom=3, onion=3, tomato=3))
rec('capsicum_crunch', 'Capsicum Crunch', 21, T, dict(capsicum=5, onion=3))
rec('veggie_delight', 'Veggie Delight', 23, T, dict(capsicum=3, olive=4, onion=3, mushroom=3))
rec('sweetcorn_sunny', 'Sunny Sweetcorn', 26, T, dict(corn=4, capsicum=3))
rec('ham_mushroom', 'Ham & Mushroom', 29, T, dict(ham=4, mushroom=4))
rec('hawaiian', 'Hawaiian', 32, T, dict(ham=4, pineapple=4))
rec('pesto_garden', 'Pesto Garden', 36, 'pesto', dict(tomato=4, olive=3))
rec('green_meadow', 'Green Meadow', 38, 'pesto', dict(spinach=4, mushroom=3))
rec('white_mushroom', 'Creamy Mushroom', 41, 'white_sauce', dict(mushroom=5, spinach=3))
rec('cheesy_duo', 'Cheesy Duo', 44, T, dict(cheddar=3))
rec('bbq_chicken', 'BBQ Chicken', 48, 'bbq', dict(chicken=4, onion=3))
rec('spicy_veg', 'Spicy Veg', 52, T, dict(jalapeno=4, capsicum=3, onion=3))
rec('bacon_corn', 'Bacon & Corn', 55, 'white_sauce', dict(bacon=4, corn=3))
rec('sausage_feast', 'Sausage Feast', 61, T, dict(sausage=4, pepperoni=3, onion=2))
rec('supreme', 'Supreme', 62, T, dict(pepperoni=3, sausage=3, mushroom=3, onion=2, capsicum=2, olive=3))
rec('four_cheese', 'Four Cheese', 67, 'white_sauce', dict(cheddar=2, parmesan=2, blue_cheese=2))
rec('seaside', 'Seaside', 71, 'white_sauce', dict(shrimp=5, basil=3))
rec('forest_feast', 'Forest Feast', 38, 'pesto', dict(mushroom=4, olive=3, spinach=3), signature=1)
rec('smoky_bear', 'Smoky Bear', 55, 'bbq', dict(bacon=4, corn=3, cheddar=2), signature=2)
rec('harbour_fire', 'Harbour Fire', 71, T, dict(shrimp=4, jalapeno=3, parmesan=2), signature=3)
RB = {r['id']: r for r in REC}

PERS = dict(patient=(1.5, 1.0, .8), hungry=(.85, 1.1, .9), friendly=(1.2, 1.2, .8), excitedChild=(1.0, .9, .6), regular=(1.1, 1.1, 1.0), vip=(1.0, 2.0, 1.15), difficult=(1.0, 1.4, 1.3))
CUST = [dict(id=a, name=b, species=s, personality=p, unlockLevel=u, greeting=g, thanks=t, notQuite=n) for a, b, s, p, u, g, t, n in (
    ('hazel', 'Hazel', 'rabbit', 'friendly', 1, 'Hello! It smells lovely in here.', 'Oh, that is perfect!', 'Not quite what I asked, but thank you!'),
    ('fern', 'Fern', 'frog', 'patient', 1, 'No hurry at all.', 'Worth every minute.', 'Hmm, a little different today.'),
    ('puddle', 'Puddle', 'duck', 'friendly', 3, 'Pizza day! Best day!', 'Quack-tastic!', 'Oops, close enough!'),
    ('pip', 'Pip', 'mouse', 'excitedChild', 6, 'Can I have pizza? Please?', 'Wow! Wow! Wow!', 'It is still pizza!'),
    ('maple', 'Maple', 'cat', 'regular', 9, 'My usual spot, please.', 'Just how I like it.', 'You can do better, I know it.'),
    ('truffle', 'Truffle', 'pig', 'hungry', 14, 'My tummy is rumbling!', 'Delicious! All gone!', 'I will still eat it.'),
    ('rusty', 'Rusty', 'fox', 'hungry', 22, 'I ran all the way here!', 'That hit the spot!', 'Something is missing…'),
    ('quill', 'Quill', 'owl', 'difficult', 34, 'I have a very exact order.', 'Precisely correct. Bravo.', 'I did write it all down.'),
    ('lotus', 'Lotus', 'panda', 'vip', 45, 'I have heard about this place.', 'Magnificent!', 'I expected a touch more care.'),
    ('monty', 'Monty', 'badger', 'vip', 60, 'A table and your finest, please.', 'Splendid. Simply splendid.', 'Not your finest, I fear.'))]
CU = {c['id']: c['unlockLevel'] for c in CUST}

NAMES = '''First Slice|Saucy Start|Cheese, Please|Garden Fresh|Two at the Door|Rolling Along|Basil Breeze|Small and Tall|Thin or Thick|Grand Opening
Pepperoni Parade|Slice and Dice|Mushroom Morning|Hungry Hour|Lunch Rush|No Tears, Chef|Cottage Supper|Double Trouble|Busy Paws|Twenty Smiles
Crunch Time|Market Day|Olive Branch|Veggie Voices|Full Baskets|Corn Harvest|Golden Afternoon|Pantry Puzzle|Ham It Up|Picnic Orders|Rainy Regulars|Sunny Islands|Sweet and Salty|Owl Sees All|Street Fair
Going Green|Pesto Party|Leafy Lunch|Big and Little|Oven Shuffle|Cream Dream|White Out|Three Sauces|Say Cheddar|A Very Important Panda|Juggling Act|Winner, Winner|Smoke Signals|BBQ Evening|Halfway There
Hot Tickets|Pepper Power|Half and Half|Split Decisions|Sizzle Street|Breakfast Club|Extra Everything|Parmesan Snow|Please and No Onions|Monty Arrives|Sausage Sunday|Supreme Team|Six Toppings|Fussy Friday|Second Oven
Twin Flames|Four Cheese Festival|Tight Pantry|Every Crumb Counts|Blue Moon|Harbour Night|Shrimp Season|Four at the Bar|Night Market|Thrifty Thursday|Crowded House|Little Waste|Orchestra of Ovens|Storm Supplies|Triple Batch
Critics in Town|Red Carpet|Precision Baking|Wedding Party|Marathon Morning|The Long Queue|Chef's Table|Perfect Ten|Golden Slice|Founders' Day|Lantern Festival|Grand Banquet|The Inspector|Full Steam|Town Parade|Hundred Guests|No Mistakes|Last Orders|Dress Rehearsal|The Great Pizza Day'''.replace('\n', '|').split('|')
assert len(NAMES) == 100, len(NAMES)

SZ = dict(small=.8, medium=1.0, large=1.25)
CH = dict(small=3, medium=4, large=5)
SL = dict(small=4, medium=6, large=8)


def value(o):
    """Must match RewardManager.orderValue in Dart."""
    v = 12 + dict(small=0, medium=3, large=6)[o['size']] + sum(t['count'] for t in o['toppings']) * .7
    v += (2 if o['sauce'] != T else 0) + (3 if any(t['half'] != 'whole' for t in o['toppings']) else 0) + (1 if o['bake'] != 'perfect' else 0)
    return math.floor(v + .5)


def scale(n, size): return max(2, math.floor(n * SZ[size] + .5))


def order(rnd, rid, cust, size='medium', crust='regular', bake='perfect', slices=None, half=None, tweak=None):
    r = RB[rid]; note = ''
    tops = [dict(id=t['id'], count=scale(t['count'], size), half='whole') for t in r['toppings']]
    cheese = CH[size]
    if half:
        b = RB[half]; mine, theirs = {t['id'] for t in r['toppings']}, {t['id'] for t in b['toppings']}
        both = mine & theirs
        f = lambda q, side: [dict(id=t['id'], count=max(2, math.ceil(scale(t['count'], size) * .6)), half=side) for t in q['toppings'] if t['id'] not in both]
        tops = f(r, 'left') + f(b, 'right'); note = f"Half {r['name']}, half {b['name']}!"
    elif tweak == 'extra_cheese': cheese += 2; note = 'Extra cheese, please!'
    elif tweak == 'no' and len(tops) > 2: x = rnd.choice(tops); tops.remove(x); note = f"No {BY[x['id']]['name'].lower()}, please!"
    elif tweak == 'extra' and tops: x = rnd.choice(tops); x['count'] += 2; note = f"Extra {BY[x['id']]['name'].lower()}, please!"
    if bake != 'perfect' and not note: note = dict(light='Lightly baked, please.', wellDone='Well done, please!')[bake]
    o = dict(customer=cust, recipe=rid, size=size, crust=crust, sauce=r['sauce'], cheese=r['cheese'], cheeseCount=cheese, toppings=tops, bake=bake,
             sliceCount=slices or SL[size], note=note)
    o['value'] = value(o); return o


def finish(id, number, name, focus, orders, gaps, ovens, waiting, patience, rnd, margin=1.6, prepared=None, time_goal=None, objective=None, limited=False, unlock=None):
    t = 1500
    for i, o in enumerate(orders): o['arrivalMs'] = t; t += int(gaps * 1000 * rnd.uniform(.85, 1.15))
    need = {}
    for o in orders:
        for k, n in [(o['sauce'], 1), (o['cheese'], o['cheeseCount'])] + [(x['id'], x['count']) for x in o['toppings']]: need[k] = need.get(k, 0) + n
    prepared = prepared or {}
    raw = {'dough': math.ceil(len(orders) * (1.15 if limited else 1.5)) + (0 if limited else 1)}
    for k, n in need.items():
        batches = math.ceil(max(0, n - prepared.get(k, 0)) / BY[k]['prep']['outputQuantity'])
        raw[k] = max(1, batches if limited else math.ceil(batches * margin))
    avail = [k for k in BY if k in need or k == 'dough']
    st = {'dough', 'oven', 'cutting'} | {BY[k]['prep']['station'] for k in avail}
    total = sum(o['value'] for o in orders)
    return dict(id=id, number=number, name=name, focus=focus, unlockDay=unlock or number, ovens=ovens, maxWaiting=waiting, patienceMs=int(patience * 1000), limitedStock=limited,
                targetCoins=int(total * .55), twoStarCoins=int(total * .8), threeStarCoins=int(total * (1 + min(number, 80) * .002)), timeGoalMs=time_goal, objective=objective,
                ingredients=avail, stations=sorted(st), rawStock=raw, preparedStock=prepared, orders=orders)


def obj(t, n, text, reward): return dict(type=t, value=n, text=text, reward=reward)


def pick_rec(rnd, day, recent):
    a = [r for r in REC if r['unlockLevel'] <= day and not r['signature']]
    return rnd.choices(a, [(.15 if r['id'] in recent else 1) * (.25 if r['id'] == 'classic_cheese' and day > 12 else 1) * (3.5 if day - r['unlockLevel'] < 4 else 1 + r['unlockLevel'] / 40) for r in a])[0]['id']


def pick_cust(rnd, day, recent):
    a = [c for c in CU if CU[c] <= day and c not in recent] or ['hazel']
    return rnd.choices(a, [4 if day - CU[c] < 2 and CU[c] > 1 else 1.6 if day > 80 and c in ('lotus', 'monty') else 1 for c in a])[0]


def day(n):
    rnd = random.Random(4200 + n); name = NAMES[n - 1]; k = dict(id=f'day_{n}', number=n, name=name, rnd=rnd)
    c = lambda cust, size='medium', **kw: order(rnd, kw.pop('r', 'classic_cheese'), cust, size, **kw)
    if n == 1: return finish(**k, focus='Make your first pizza', orders=[c('hazel')], gaps=1, ovens=1, waiting=1, patience=600, prepared=dict(tomato_sauce=3, mozzarella=10))
    if n == 2: return finish(**k, focus='Cook your own sauce', orders=[c('fern'), c('hazel')], gaps=70, ovens=1, waiting=1, patience=600, prepared=dict(mozzarella=14))
    if n == 3: return finish(**k, focus='Grate fresh cheese', orders=[c('puddle'), c('fern')], gaps=70, ovens=1, waiting=1, patience=600, prepared=dict(tomato_sauce=1))
    if n == 4: return finish(**k, focus='Chop vegetables', orders=[c('hazel', r='margherita'), c('puddle', r='margherita')], gaps=70, ovens=1, waiting=1, patience=600, prepared=dict(tomato_sauce=2, mozzarella=10))
    if n == 5: return finish(**k, focus='Cook while the oven works', orders=[c('fern', r='margherita'), c('hazel')], gaps=20, ovens=1, waiting=2, patience=600, prepared=dict(tomato_sauce=2, mozzarella=10))
    if n == 10: pass
    tier = 1 if n <= 10 else 2 if n <= 20 else 3 if n <= 35 else 4 if n <= 50 else 5 if n <= 65 else 6 if n <= 80 else 7
    count = {1: 3, 2: 3 + (n - 10) // 4, 3: 5 + (n - 20) // 6, 4: 6 + (n - 35) // 6, 5: 7 + (n - 50) // 6, 6: 8 + (n - 65) // 5, 7: 9 + (n - 80) // 5}[tier]
    waiting = {1: 1 if n < 8 else 2, 2: 2, 3: 2 if n < 26 else 3, 4: 3, 5: 3, 6: 4 if n >= 73 else 3, 7: 4}[tier]
    gaps = {1: 55, 2: 46, 3: 42, 4: 38, 5: 36, 6: 32, 7: 30}[tier] - (n % 10) * .4
    patience = {1: 420, 2: 330, 3: 300, 4: 290, 5: 280, 6: 280, 7: 270}[tier]
    ovens = 1 if n < 50 else 2 if n < 78 else 3
    orders, rr, rc = [], [], []
    for i in range(count):
        rid, cust = pick_rec(rnd, n, rr[-2:]), pick_cust(rnd, n, rc[-waiting:]); rr.append(rid); rc.append(cust)
        size = 'medium' if n < 8 else rnd.choice(['small', 'medium', 'large'] if n >= 20 or n in (8, 10) else ['medium', 'large', 'medium'])
        crust = 'regular' if n < 9 else rnd.choice(['thin', 'regular', 'thick'] if n >= 36 or n in (9, 10) else ['regular', 'regular', 'thin', 'thick'])
        bake = 'perfect' if n < 36 else rnd.choices(['perfect', 'light', 'wellDone'], [6, 1, 1.4])[0]
        slices = None if n < 18 else rnd.choice([None, None, None, 4, 6, 8] + ([10] if n > 80 else []))
        half = None
        if n >= 53 and rnd.random() < (.8 if n in (53, 54) else .28):
            mates = [r['id'] for r in REC if r['unlockLevel'] <= n and not r['signature'] and r['sauce'] == RB[rid]['sauce'] and r['id'] != rid and r['toppings'] and 1 <= len(r['toppings']) <= 3
                     and not {t['id'] for t in r['toppings']} & {t['id'] for t in RB[rid]['toppings']}]
            if mates and 1 <= len(RB[rid]['toppings']) <= 3 and rid != 'classic_cheese': half = rnd.choice(mates); bake = 'perfect'
        tweak = None if n < 24 else rnd.choice([None] * (5 if n < 51 else 2) + ['extra_cheese', 'no', 'extra'])
        if tweak and not half: bake = 'perfect'
        orders.append(order(rnd, rid, cust, size, crust, bake, slices, half, tweak))
    goal = int((gaps * (count - 1) + 150) * 1000) if n > 20 and n % 5 == 0 else None
    limited = 66 <= n <= 80 and n % 2 == 0 or n > 80 and n % 5 == 1
    o = None
    if goal: o = obj('fast', goal // 1000, f'Close the shop within {goal // 60000}:{goal // 1000 % 60:02d}', 25 + n // 4)
    elif limited: o = obj('noWaste', 0, 'Throw no pizza away', 20 + n // 4)
    elif n >= 12: o = [obj('perfect', max(1, count // 2), f'Serve {max(1, count // 2)} perfect pizza' + ('s' if count // 2 > 1 else ''), 15 + n // 4), obj('happyAll', 0, 'Keep every guest until served', 15 + n // 4),
                       obj('parallel', min(4, 2 + n // 30), f'Run {min(4, 2 + n // 30)} kitchen jobs at once', 15 + n // 4), obj('noBurn', 0, 'Burn nothing today', 15 + n // 4)][n % 4]
    new = [BY[i]['name'] for i in BY if BY[i]['unlockLevel'] == n] + [c['name'] for c in CUST if c['unlockLevel'] == n and n > 1]
    focus = 'New today: ' + ', '.join(new) if new else {1: 'Practise the basics', 2: 'Prepare toppings ahead', 3: 'Prep while the oven bakes', 4: 'Plan sauces, sizes and the oven', 5: 'Read special requests closely', 6: 'Every ingredient counts' if limited else 'Keep every oven busy', 7: 'Show the town your best'}[tier]
    return finish(**k, focus=focus, orders=orders, gaps=gaps, ovens=ovens, waiting=waiting, patience=patience, limited=limited, time_goal=goal, objective=o,
                  prepared={T: 1, 'mozzarella': 5} if n < 36 else {})


def challenges():
    def ch(i, name, focus, unlock, recs, o, gaps=34, ovens=1, waiting=3, patience=280, limited=False, sizes=('medium',), half=(), **kw):
        rnd = random.Random(900 + i); cs = [c for c in CU if CU[c] <= unlock]; rnd.shuffle(cs)
        os_ = [order(rnd, r, cs[j % len(cs)], sizes[j % len(sizes)], half=half[j] if j < len(half) else None, **kw) for j, r in enumerate(recs)]
        goal = o['value'] * 1000 if o['type'] == 'fast' else None
        return finish(f'challenge_{i}', i, name, focus, os_, gaps, ovens, waiting, patience, rnd, limited=limited, objective=o, time_goal=goal, unlock=unlock)
    CC, M, P_ = 'classic_cheese', 'margherita', 'pepperoni'
    return [
        ch(1, 'Cheese Dash', 'Four cheese pizzas, against the clock', 6, [CC] * 4, obj('fast', 300, 'Finish within 5:00', 40), gaps=15),
        ch(2, 'Steady Paws', 'Make every Margherita perfect', 10, [M] * 3, obj('perfect', 3, 'Serve 3 perfect pizzas', 50), patience=420),
        ch(3, 'One Dough Each', 'Just enough dough to go around', 15, [P_, 'mushroom', M, P_], obj('noWaste', 0, 'Throw no pizza away', 50), limited=True),
        ch(4, 'Busy Kitchen', 'Keep three jobs running together', 20, ['cottage_garden', 'pepperoni_mushroom', 'onion_lover', P_], obj('parallel', 3, 'Run 3 kitchen jobs at once', 55)),
        ch(5, 'Big Family', 'Large pizzas only', 28, ['veggie_delight', P_, 'sweetcorn_sunny', 'capsicum_crunch'], obj('happyAll', 0, 'Keep every guest until served', 60), sizes=('large',), patience=330),
        ch(6, 'Island Holiday', 'Everybody wants pineapple', 33, ['hawaiian'] * 5, obj('perfect', 3, 'Serve 3 perfect pizzas', 65), sizes=('small', 'medium', 'large')),
        ch(7, 'Sauce Switch', 'A different sauce each time', 48, ['pesto_garden', 'white_mushroom', 'bbq_chicken', M, 'green_meadow'], obj('noBurn', 0, 'Burn nothing', 70)),
        ch(8, 'Crispy Club', 'Well done, every one', 50, [P_, 'bbq_chicken', 'ham_mushroom', 'cheesy_duo'], obj('perfect', 3, 'Serve 3 perfect pizzas', 75), bake='wellDone', ovens=2),
        ch(9, 'Half and Half Hour', 'Two flavours on every pizza', 54, [P_, 'capsicum_crunch', 'hawaiian', 'mushroom'], obj('perfect', 2, 'Serve 2 perfect pizzas', 80), half=('mushroom', M, 'onion_lover', P_), ovens=2, patience=330),
        ch(10, 'Cheese Council', 'Four cheeses, five judges', 68, ['four_cheese'] * 5, obj('happyAll', 0, 'Keep every guest until served', 90), ovens=2, sizes=('medium', 'small')),
        ch(11, 'Empty Pantry', 'Exact stock, big appetites', 75, ['supreme', 'seaside', 'sausage_feast', 'bacon_corn', 'spicy_veg'], obj('noWaste', 0, 'Throw no pizza away', 100), limited=True, ovens=2, patience=330),
        ch(12, "Bruno's Final Test", 'Everything you have learned', 90, ['supreme', 'four_cheese', 'bbq_chicken', 'seaside', 'veggie_delight', 'sausage_feast', 'bacon_corn', 'pesto_garden'], obj('perfect', 5, 'Serve 5 perfect pizzas', 200), ovens=3, waiting=4, gaps=30, sizes=('large', 'medium', 'small'))]


UPG = [dict(id=i, name=n, text=t, icon=ic, unlockDay=u, costs=c, effects=e) for i, n, t, ic, u, c, e in (
    ('oven_speed', 'Hotter Oven', 'Pizzas bake faster', 'flame', 3, [80, 200, 450], [1.0, 1.15, 1.3, 1.5]),
    ('oven_slots', 'Wider Oven', 'Pizzas each oven can hold', 'flame', 12, [350], [1, 2]),
    ('oven_count', 'Extra Oven', 'Ovens in your kitchen', 'flame', 20, [500, 1400], [1, 2, 3]),
    ('dough', 'Marble Worktop', 'Dough rolls out faster', 'upgrade', 4, [60, 160, 380], [1.0, 1.3, 1.6, 2.0]),
    ('grater', 'Super Grater', 'More cheese from each block', 'upgrade', 5, [70, 180, 400], [1.0, 1.3, 1.6, 2.0]),
    ('knife', 'Sharper Knives', 'Fewer chops for each ingredient', 'upgrade', 7, [70, 180, 400], [1.0, 1.25, 1.6, 2.0]),
    ('sauce', 'Copper Pot', 'Extra servings from each pot', 'upgrade', 8, [80, 200, 420], [0, 1, 2, 4]),
    ('storage', 'Bigger Bowls', 'Extra room for prepared food', 'bag', 10, [90, 220, 480], [0, 8, 16, 28]),
    ('assembly', 'Quick Hands', 'Pieces placed with each helper tap', 'wand', 11, [100, 260, 520], [1, 2, 3, 8]),
    ('decor', 'Cosy Corner', 'Guests wait longer and tip more', 'heart', 6, [100, 250, 550, 1100], [1.0, 1.08, 1.16, 1.25, 1.35]),
    ('kitchen', 'Chef\'s Kitchen', 'Signature recipes for Relaxed and Time modes', 'trophy', 40, [600, 1200, 2000], [0, 1, 2, 3]))]

if __name__ == '__main__':
    dump('ingredients/ingredients.json', ING); dump('recipes/recipes.json', REC)
    dump('customers/customers.json', dict(personalities={k: dict(patienceFactor=a, tipFactor=b, strictness=c) for k, (a, b, c) in PERS.items()}, customers=CUST))
    dump('levels/levels.json', [day(n) for n in range(1, 101)]); dump('levels/challenges.json', challenges()); dump('upgrades/upgrades.json', UPG)
    print('levels', 100, 'orders', sum(len(day(n)['orders']) for n in range(1, 101)))
