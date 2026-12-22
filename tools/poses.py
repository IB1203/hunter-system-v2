import math, json, sys
G = 90.0  # ground y
L = dict(torso=24, neck=9, ua=13, fa=12, th=20, sh=19)

def d(a):  # direction for angle a (deg): 0=down, 90=+x, 180=up, -90=-x
    r = math.radians(a); return (math.sin(r), math.cos(r))
def add(p, v, l): return (p[0] + v[0] * l, p[1] + v[1] * l)

def ik(root, target, l1, l2, bend):
    dx, dy = target[0] - root[0], target[1] - root[1]
    dist = math.hypot(dx, dy)
    dist = min(dist, l1 + l2 - 0.01); dist = max(dist, abs(l1 - l2) + 0.01)
    ux, uy = dx / math.hypot(dx, dy), dy / math.hypot(dx, dy)
    tgt = (root[0] + ux * dist, root[1] + uy * dist)
    a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
    h = math.sqrt(max(0, l1 * l1 - a * a))
    mid = (root[0] + ux * a, root[1] + uy * a)
    knee = (mid[0] + bend * h * uy, mid[1] - bend * h * ux)
    return knee, tgt

def build(hip, torso, head=None, arms=None, legs=None, far_arms=None, far_legs=None,
          neckext=0):
    """arms/legs: ('a', ang1, ang2) FK  or  ('ik', (x,y), bend).  returns 11 joints"""
    head = torso if head is None else head
    neck = add(hip, d(torso), L['torso'])
    hd = add(neck, d(head), L['neck'] + neckext)
    def limb(root, spec, l1, l2):
        if spec[0] == 'a':
            j = add(root, d(spec[1]), l1); e = add(j, d(spec[2]), l2); return j, e
        j, e = ik(root, spec[1], l1, l2, spec[2]); return j, e
    arms = arms or ('a', 0, 0); legs = legs or ('a', 0, 0)
    if far_arms is None:
        far_arms = arms if arms[0] == 'ik' else ('a', arms[1] + 12, arms[2] + 12)
    if far_legs is None:
        far_legs = legs if legs[0] == 'ik' else ('a', legs[1] - 10, legs[2] - 10)
    en, hn = limb(neck, arms, L['ua'], L['fa'])
    ef, hf = limb(neck, far_arms, L['ua'], L['fa'])
    kn, fn = limb(hip, legs, L['th'], L['sh'])
    kf, ff = limb(hip, far_legs, L['th'], L['sh'])
    return [hd, neck, hip, en, hn, kn, fn, ef, hf, kf, ff]

def ground(j, fx=None, foot_idx=(6, 10)):
    """shift so lowest foot is on ground; optionally x so near foot at fx"""
    low = max(j[i][1] for i in foot_idx)
    dy = G - low
    dx = (fx - j[6][0]) if fx is not None else 0
    return [(p[0] + dx, p[1] + dy) for p in j]

def stand(fx=45, torso=180, hipdx=0, **kw):
    hip = (fx + hipdx, 51)
    return ground(build(hip, torso, **kw), fx)

ANIMS = {}
def anim(name, ms, frames, lines=(), weights=False, band=False, kind='fig'):
    ANIMS[name] = dict(ms=ms, frames=frames, lines=list(lines), weights=weights, band=band, kind=kind)

DOWN = ('a', 0, 0)
# ---------------- squat family ----------------
def squat_pose(depth, fx=45, arms=('a', 90, 90), lean=40):
    # depth 0..1
    hip = (fx - 15 * depth, 51 + 17 * depth)
    return build(hip, 180 - lean * depth, arms=arms,
                 legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 3, G), 1))
anim('squat', 2200, [squat_pose(0, arms=('a', 20, 20)), squat_pose(1)])
anim('squat_weighted', 2200, [squat_pose(0, arms=('a', 150, 20)), squat_pose(1, arms=('a', 150, 60))], weights=True)
anim('squat_pulse', 1100, [squat_pose(0.55), squat_pose(0.85)])
anim('deep_squat', 3000, [squat_pose(0.95, arms=('a', 120, 160), lean=30), squat_pose(1.0, arms=('a', 100, 170), lean=24)])
anim('chair_squat', 2400, [squat_pose(0, arms=('a', 20, 20)), squat_pose(0.8)],
     lines=[(22, 66, 36, 66), (22, 66, 22, 90)])
wall_x = 22
def wallsit(): return build((wall_x + 4, 70), 180, arms=('a', 20, 20), legs=('ik', (wall_x + 24, G), 1), far_legs=('ik', (wall_x + 23, G), 1))
anim('wall_sit', 3000, [wallsit(), [(p[0], p[1] + 0.8) for p in wallsit()]], lines=[(wall_x - 3, 10, wall_x - 3, 90)])

# thruster
anim('thruster', 2400, [squat_pose(1, arms=('a', 120, 30), lean=30),
                        stand(45, arms=('a', 178, 178))], weights=True)

# ---------------- lunge ----------------
def lunge_pose(depth, fx=45):
    # front foot at fx+14, back foot at fx-16
    hip = (fx - 1, 51 + 15 * depth)
    return build(hip, 180 - 6 * depth, arms=('a', 8, 8),
                 legs=('ik', (fx + 17, G), 1), far_legs=('ik', (fx - 17 - 3 * depth, G - 2 * depth), 1))
def lunge_pose2(depth, fx=45, arms=('a', 8, 8)):
    hip = (fx, 51 + 15 * depth)
    # back foot: toes planted, heel up (knee near ground)
    return build(hip, 180, arms=arms,
                 legs=('ik', (fx + 16, G), 1), far_legs=('ik', (fx - 16 - 2 * depth, G - 3 * depth), -1))
anim('lunge', 2400, [lunge_pose2(0), lunge_pose2(1)])
anim('lunge_weighted', 2400, [lunge_pose2(0), lunge_pose2(1)], weights=True)
def jump_lunge_pose(air):
    p = lunge_pose2(1 - air)
    return [(x, y - 14 * air) for x, y in p]
anim('jump_lunge', 1500, [lunge_pose2(1), jump_lunge_pose(1.0)])

# ---------------- hinge ----------------
def hinge_pose(t, fx=45, arms=None, legs_bend=1):
    ang = 180 - 85 * t
    hip = (fx - 14 * t, 51 + 2 * t)
    arms = arms or ('a', 5, 5)
    return build(hip, ang, head=ang + 8 * t, arms=arms,
                 legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 2, G), 1))
anim('hinge', 2600, [hinge_pose(0), hinge_pose(1, arms=('a', 5, 5))])
anim('hinge_weighted', 2600, [hinge_pose(0), hinge_pose(1)], weights=True)
def slrdl(t, fx=45):
    ang = 180 - 85 * t
    hip = (fx - 6 * t, 51 + 1 * t)
    return build(hip, ang, head=ang + 8 * t, arms=('a', 5, 5),
                 legs=('ik', (fx, G), 1), far_legs=('a', -90 * t - 4 + 8 * (1 - t), -90 * t - 4 + 8 * (1 - t)))
anim('single_leg_rdl', 2800, [slrdl(0), slrdl(1)])

# ---------------- push-ups ----------------
def pushup(alpha, tx=8, hand_x=None, head_dx=0):
    # body straight line from toes at (tx,G); alpha degrees above horizontal
    a = math.radians(alpha)
    ux, uy = math.cos(a), -math.sin(a)   # direction from toes toward head
    hip = (tx + 40 * ux, G - 4 + 40 * uy + 4 * (1 - 1))  # leg len 39 ~ 40
    shoulder = (hip[0] + 24 * ux, hip[1] + 24 * uy)
    torso_ang = math.degrees(math.atan2(ux, -(-uy))) if False else None
    # torso angle: direction hip->neck as FK angle
    ang = math.degrees(math.atan2(ux, uy))
    hx = hand_x if hand_x is not None else tx + 40 * math.cos(math.radians(24)) + 24 * math.cos(math.radians(24))
    hip = (hip[0], hip[1])
    return build(hip, ang, head=ang - 10, arms=('ik', (hx, G), -1), far_arms=('ik', (hx + 2, G), -1),
                 legs=('ik', (tx, G), 1), far_legs=('ik', (tx - 1, G), 1))
HX = 8 + 64 * math.cos(math.radians(24))
anim('push_up', 2000, [pushup(24, hand_x=HX), pushup(7, hand_x=HX)])
def inc(alpha, hand_y_off=0, tx=8, hx=None):
    return pushup(alpha, tx, hx)
anim('knee_push_up', 2000, [
    build((40, 70), 180 - 70 + 0, head=95, arms=('ik', (68, G), -1), far_arms=('ik', (70, G), -1), legs=('a', -95, -95)),
    build((46, 80), 180 - 82, head=88, arms=('ik', (68, G), -1), far_arms=('ik', (70, G), -1), legs=('a', -95, -95)),
])
# wall push-up (standing, hands on wall at x=75)
def wallpu(t):
    fx = 28
    hip = (fx + 14 * t, 51); 
    sh_x = fx + 12 + 16 * t
    ang = 180 - math.degrees(math.atan2(sh_x - hip[0], 24 * 0.9)) 
    return build(hip, 180 - (8 + 24 * (1 - t)) * -1 * -1, head=None, arms=('ik', (78, 32), -1), far_arms=('ik', (79, 33), -1),
                 legs=('a', 0, 0))
def wallpu2(t):
    # body straight lean; toes planted at fx
    fx = 24
    lean = 18 + 22 * (1 - t)   # degrees from vertical; t=1 close to wall
    lean = 14 if t else 26
    L_total = 39 + 24
    hip = (fx + 39 * math.sin(math.radians(lean)), G - 39 * math.cos(math.radians(lean)))
    ang = 180 - lean
    sh = (hip[0] + 24 * math.sin(math.radians(lean)), hip[1] - 24 * math.cos(math.radians(lean)))
    wall = 78
    return build(hip, ang, head=ang, arms=('ik', (wall, sh[1] + 2), -1), far_arms=('ik', (wall + 1, sh[1] + 4), -1),
                 legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 1, G), 1))
anim('wall_push_up', 2000, [wallpu2(0), wallpu2(1)], lines=[(78, 5, 78, 90)])
def incline(alpha_top, alpha_bot):
    pass
def inclinepu(t):
    # hands on bench height 22 at x=hx, toes at tx
    tx, hx, bh = 10, 56, 24
    top = t == 0
    # shoulder height above ground
    sh_h = bh + (25 if top else 9)
    L_total = 63.5
    dxs = math.sqrt(max(1, L_total ** 2 - sh_h ** 2))
    sx = tx + dxs
    ang = math.degrees(math.atan2(sx - tx, -(sh_h - 0) * -1)) 
    # direction toes->shoulder
    ux, uy = (sx - tx) / L_total, -sh_h / L_total
    hip = (tx + 40 * ux, G + 40 * uy)
    a = math.degrees(math.atan2(ux, uy))
    return build(hip, a, head=a - 8, arms=('ik', (hx, G - bh), -1), far_arms=('ik', (hx + 2, G - bh), -1),
                 legs=('ik', (tx, G), 1), far_legs=('ik', (tx - 1, G), 1))
anim('incline_push_up', 2000, [inclinepu(0), inclinepu(1)], lines=[(50, G - 24, 78, G - 24), (52, G - 24, 52, G), (76, G - 24, 76, G)])
def declinepu(t):
    tx, hx, bh = 10, 66, 0
    # feet elevated 22
    top = t == 0
    sh_h = (25 if top else 9) 
    L_total = 63.5
    toe_y = G - 22
    dy = (G - sh_h) - toe_y
    dxs = math.sqrt(max(1, L_total ** 2 - dy ** 2))
    sx = tx + dxs
    ux, uy = dxs / L_total, dy / L_total
    hip = (tx + 40 * ux, toe_y + 40 * uy)
    a = math.degrees(math.atan2(ux, uy))
    return build(hip, a, head=a - 12, arms=('ik', (hx, G), -1), far_arms=('ik', (hx + 2, G), -1),
                 legs=('ik', (tx, toe_y), 1), far_legs=('ik', (tx - 1, toe_y), 1))
anim('decline_push_up', 2000, [declinepu(0), declinepu(1)], lines=[(0, G - 22, 18, G - 22), (4, G - 22, 4, G), (16, G - 22, 16, G)])

# pike push-up: hips high
def pike(t):
    hx, fx = 52, 22
    hip = (37, 36 if t == 0 else 44)
    neck = (hx - 2 + (0 if t == 0 else 12), 62 if t == 0 else 72)
    ang = math.degrees(math.atan2(neck[0] - hip[0], neck[1] - hip[1]))
    return build(hip, ang, head=ang - 40 if t else ang - 20, arms=('ik', (hx, G), -1), far_arms=('ik', (hx + 2, G), -1),
                 legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 1, G), 1))
anim('pike_push_up', 2200, [pike(0), pike(1)])

# plank (hold) with subtle motion; elbows
def plank(bob=0, tx=8):
    ang = 90 - 6
    sh_h = 22 + bob
    L_total = 63.5
    dxs = math.sqrt(L_total ** 2 - sh_h ** 2)
    sx = tx + dxs
    ux, uy = dxs / L_total, -sh_h / L_total
    hip = (tx + 40 * ux, G - 4 * 0 + 40 * uy)
    a = math.degrees(math.atan2(ux, uy))
    return build(hip, a, head=a - 8, arms=('ik', (sx + 1, G), -1), far_arms=('ik', (sx + 3, G), -1),
                 legs=('ik', (tx, G), 1), far_legs=('ik', (tx - 1, G), 1))
anim('plank', 2400, [plank(0), plank(2)])
def kneeplank(bob=0):
    return build((38, 74 + bob), 180 - 86, head=96, arms=('ik', (68, G), -1), far_arms=('ik', (70, G), -1), legs=('a', -92, -92))
anim('knee_plank', 2400, [kneeplank(0), kneeplank(1.5)])
# shoulder taps
def tap(t):
    p = plank(0)
    if t:
        sh = p[1]
        # near hand to opposite shoulder
        hand = (sh[0] + 4, sh[1] - 8)
        e = ik(sh, hand, L['ua'], L['fa'], 1)[0]
        p[3] = e; p[4] = hand
        p = [(x, y) for x, y in p]
    return p
anim('shoulder_tap', 1600, [tap(0), tap(1)])
# mountain climber
def mc(t):
    p = plank(0)
    hip = p[2]
    if t == 0:
        kn, ft = ik(hip, (hip[0] + 24, G - 14), L['th'], L['sh'], 1)
        p[5], p[6] = kn, ft
    else:
        kn, ft = ik(hip, (hip[0] + 24, G - 14), L['th'], L['sh'], 1)
        p[9], p[10] = kn, ft
        p[5], p[6] = ik(hip, (8, G), L['th'], L['sh'], 1)
    return p
anim('mountain_climber', 700, [mc(0), mc(1)])
# inchworm: stand -> fold -> plank -> fold
def fold_pose(fx=45):
    hip = (fx - 4, 52)
    return build(hip, 180 - 150, head=40, arms=('a', 4, 4), legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 1, G), 1))
def fold_hands(fx=46):
    hip = (fx - 10, 48)
    return build(hip, 180 - 150, head=40, arms=('ik', (fx + 8, G), 1), far_arms=('ik', (fx + 10, G), 1),
                 legs=('ik', (fx - 20, G), 1), far_legs=('ik', (fx - 21, G), 1))
anim('inchworm', 3200, [stand(40), fold_hands(40), [(x - 0, y) for x, y in plank(0, tx=14)], fold_hands(40)])
# burpee
def squat_hands(fx=40):
    hip = (fx - 12, 66)
    return build(hip, 180 - 100, head=60, arms=('ik', (fx + 14, G), 1), far_arms=('ik', (fx + 16, G), 1),
                 legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 1, G), 1))
def jumpup(fx=40):
    p = stand(fx, arms=('a', 178, 178))
    return [(x, y - 16) for x, y in p]
anim('burpee', 3000, [stand(40), squat_hands(40), plank(0, tx=2), squat_hands(40), jumpup(40)])
# tuck jump
def tuck(fx=45):
    hip = (fx, 48)
    p = build(hip, 175, head=178, arms=('a', 60, 90), legs=('a', 100, -30), far_legs=('a', 95, -25))
    return [(x, y - 14) for x, y in p]
anim('tuck_jump', 1400, [squat_pose(0.8, arms=('a', -40, -40)), tuck()])

# ---------------- jacks / cardio ----------------
def jack(open_):
    fx = 45
    if not open_:
        return stand(fx, arms=('a', 5, 5), far_arms=('a', 2, 2))
    p = build((fx, 49), 180, arms=('a', 160, 175), far_arms=('a', -160, -175),
              legs=('a', 22, 10), far_legs=('a', -22, -10))
    return [(x, y - 4) for x, y in p]
anim('jumping_jack', 1000, [jack(False), jack(True)])
anim('step_jack', 1400, [jack(False), jack(True)])
def run(t, fx=45, high=False):
    # alternate leg swing, arms opposite
    if t == 0:
        legs = ('a', 70 if high else 40, -20 if high else -30); far = ('a', -25, -40)
        arms = ('a', -45, 45); farm = ('a', 60, 100)
    else:
        legs = ('a', -25, -40); far = ('a', 70 if high else 40, -20 if high else -30)
        arms = ('a', 60, 100); farm = ('a', -45, 45)
    hip = (fx, 50)
    p = build(hip, 180 - 6, arms=arms, far_arms=farm, legs=legs, far_legs=far)
    low = max(p[6][1], p[10][1]); sh = (G - 3 * (1 if not high else 0)) - low
    return [(x, y + sh) for x, y in p]
anim('high_knees', 800, [run(0, high=True), run(1, high=True)])
anim('jog', 1000, [run(0), run(1)])
anim('march', 1500, [run(0, high=True), run(1, high=True)])
def kicks(t, fx=45):
    if t == 0:
        legs = ('a', -10, 150); far = ('a', 0, 0)
    else:
        legs = ('a', 0, 0); far = ('a', -10, 150)
    arms = ('a', 40, 110); farm = ('a', 50, 100)
    p = build((fx, 51), 180 - 4, arms=arms, far_arms=farm, legs=legs, far_legs=far)
    low = max(p[6][1], p[10][1]); sh = G - 2 - low if False else G - max(p[6][1], p[10][1]) 
    return [(x, y + sh) for x, y in p]
anim('butt_kicks', 800, [kicks(0), kicks(1)])
def rope(t):
    p = stand(45, arms=('a', 55, 85), far_arms=('a', 62, 92))
    return [(x, y - 5 * t) for x, y in p]
anim('jump_rope', 500, [rope(0), rope(1)])
def box(t):
    fx = 45
    if t == 0:
        arms = ('a', 100, 175); farm = ('a', 40, 150)
    else:
        arms = ('a', 40, 150); farm = ('a', 100, 175)
    hip = (fx, 51)
    return ground(build(hip, 180 - 3, arms=arms, far_arms=farm, legs=('ik', (fx + 8, G), 1), far_legs=('ik', (fx - 14, G), 1)), None)
anim('shadow_box', 700, [box(0), box(1)])
def walk(t, fx=45):
    if t == 0:
        legs = ('a', 28, -4); far = ('a', -24, -30); arms = ('a', -28, -10); farm = ('a', 28, 18)
    else:
        legs = ('a', -24, -30); far = ('a', 28, -4); arms = ('a', 28, 18); farm = ('a', -28, -10)
    p = build((fx, 51), 180, arms=arms, far_arms=farm, legs=legs, far_legs=far)
    low = max(p[6][1], p[10][1]); sh = G - low
    return [(x, y + sh) for x, y in p]
anim('walk', 1200, [walk(0), walk(1)])

# ---------------- lying / core ----------------
def supine(hip_x=62, lift=0, torso=-90, head=-92, legs=None, far_legs=None, arms=None, far_arms=None, hy=None):
    hip = (hip_x, (G - 3) if hy is None else hy)
    legs = legs or ('a', 135, 45)
    return build(hip, torso, head=head, arms=arms or ('a', -90, -90), far_arms=far_arms, legs=legs, far_legs=far_legs)
def lying(**kw):
    return supine(**kw)
anim('crunch', 1800, [
    supine(arms=('a', -150, -150), head=-92, far_arms=('a', -150, -150)),
    build((62, G - 3), -50, head=-45, arms=('a', -110, -150), far_arms=('a', -110, -150), legs=('a', 135, 45), far_legs=('a', 130, 45)),
])
anim('situp', 2400, [
    supine(arms=('a', -150, -150), far_arms=('a', -150, -150)),
    build((62, G - 3), 180 - 25 + 0, head=165, arms=('a', 75, 90), far_arms=('a', 85, 95), legs=('a', 135, 45), far_legs=('a', 130, 45)),
])
def bridge(t):
    fx = 62 + 28
    if t == 0:
        hip = (62, G - 3)
    else:
        hip = (66, G - 22)
    neck = (hip[0] - 22, G - 4)
    ang = math.degrees(math.atan2(neck[0] - hip[0], neck[1] - hip[1]))
    return build(hip, ang, head=ang - 6, arms=('a', -90, -90), far_arms=('a', -92, -92),
                 legs=('ik', (fx, G), 1), far_legs=('ik', (fx + 1, G), 1))
anim('glute_bridge', 2200, [bridge(0), bridge(1)])
def sbridge(t):
    p = bridge(t)
    hip = p[2]
    if t:
        p[9], p[10] = ik(hip, (hip[0] + 38, G - 26), L['th'], L['sh'], 1)
    return p
anim('single_leg_bridge', 2600, [bridge(0), sbridge(1)])
def legraise(t):
    hip = (62, G - 3)
    legs = ('a', 90, 90) if t == 0 else ('a', 180 - 0, 180)
    far = ('a', 88, 88) if t == 0 else ('a', 178, 178)
    # lying: legs along +x (90) on ground, raise to up (180)
    return build(hip, -90, head=-92, arms=('a', -90, -90), far_arms=('a', -92, -92), legs=('a', 90 if t == 0 else 170, 90 if t == 0 else 175),
                 far_legs=('a', 88 if t == 0 else 168, 88 if t == 0 else 172))
anim('leg_raise', 2400, [legraise(0), legraise(1)])
def revcrunch(t):
    hip = (62, G - 3 - (6 if t else 0))
    legs = ('a', 135, 45) if t == 0 else ('a', 170, 100)
    return build(hip, -90 - (0), head=-92, arms=('a', -90, -90), far_arms=('a', -92, -92), legs=legs, far_legs=legs)
anim('reverse_crunch', 2200, [revcrunch(0), revcrunch(1)])
def flutter(t):
    hip = (62, G - 3)
    a = ('a', 100, 100) ; b = ('a', 122, 122)
    return build(hip, -90, head=-92, arms=('a', -90, -90), far_arms=('a', -92, -92), legs=a if t == 0 else b, far_legs=b if t == 0 else a)
anim('flutter_kick', 800, [flutter(0), flutter(1)])
def deadbug(t):
    hip = (62, G - 3)
    if t == 0:
        arms = ('a', 180, 180); farm = ('a', -100, -100)
        legs = ('a', 135, 45 + 0); far = ('a', 150, 150)
        legs = ('a', 160, 100); far = ('a', 90, 90)
    else:
        arms = ('a', -100, -100); farm = ('a', 180, 180)
        legs = ('a', 90, 90); far = ('a', 160, 100)
    return build(hip, -90, head=-92, arms=arms, far_arms=farm, legs=legs, far_legs=far)
anim('dead_bug', 2400, [deadbug(0), deadbug(1)])
def hollow(t):
    hip = (50, G - 3)
    return build(hip, -90 - 18 - 2 * t, head=-90 - 18 - 2 * t - 6, arms=('a', -150, -170), far_arms=('a', -148, -168), legs=('a', 106 + 2 * t, 106 + 2 * t), far_legs=('a', 104, 104))
anim('hollow_hold', 2600, [hollow(0), hollow(1)])
# bicycle crunch
def bicycle(t):
    hip = (62, G - 3)
    if t == 0:
        legs = ('a', 140, 70); far = ('a', 100, 98)
    else:
        legs = ('a', 100, 98); far = ('a', 140, 70)
    return build(hip, -50, head=-48, arms=('a', -115, -150), far_arms=('a', -115, -150), legs=legs, far_legs=far)
anim('bicycle_crunch', 1400, [bicycle(0), bicycle(1)])
# superman (prone)
def superman(t):
    hip = (50, G - 4)
    return build(hip, -90 - 8 * t, head=-95 - 8 * t, arms=('a', -90 - 10 * t - 0, -92 - 10 * t), far_arms=('a', -90, -92) , legs=('a', 90 + 10 * t * 0 + 0, 90),
                 far_legs=('a', 88, 88))
anim('superman', 2200, [superman(0), build((52, G - 5), -78, head=-62, arms=('a', -100, -105), far_arms=('a', -98, -104), legs=('a', 108, 112), far_legs=('a', 106, 110))])
# quadruped kinds
def quad(hipdy=0, back=0, head_ang=None):
    hip = (30, 56 + hipdy)
    sh = (60, 56 - back)
    ang = math.degrees(math.atan2(sh[0] - hip[0], sh[1] - hip[1]))
    return build(hip, ang, head=(ang - 20 if head_ang is None else head_ang), arms=('ik', (62, G), -1), far_arms=('ik', (64, G), -1),
                 legs=('ik', (28, G), 1), far_legs=('ik', (26, G), 1))
def quad_p(lift_leg=False, lift_arm=False, back_arch=0, head=None):
    hip = (30, 56)
    p = quad(0, back_arch, head)
    if lift_leg:
        p[5], p[6] = ik(hip, (hip[0] - 38, 56 + 2), L['th'], L['sh'], 1)
    if lift_arm:
        sh = p[1]
        p[3], p[4] = ik(sh, (sh[0] + 25, sh[1] - 8), L['ua'], L['fa'], 1)
    return p
anim('bird_dog', 2600, [quad(), quad_p(True, True)])
anim('donkey_kick', 1800, [quad(), build((30, 56), math.degrees(math.atan2(30, 0)), head=70, arms=('ik', (62, G), -1), far_arms=('ik', (64, G), -1),
        legs=('ik', (30 - 8, 56 - 30), 1), far_legs=('ik', (26, G), 1))])
def cat(t):
    hip = (30, 56); sh = (60, 56)
    if t == 0:  # cat (arched up)
        hip = (30, 54); neck_y = 52
        p = build(hip, 70, head=125, arms=('ik', (62, G), -1), far_arms=('ik', (64, G), -1), legs=('ik', (28, G), 1), far_legs=('ik', (26, G), 1))
    else:  # cow (sagged)
        p = build((30, 54), 82, head=55, arms=('ik', (62, G), -1), far_arms=('ik', (64, G), -1), legs=('ik', (28, G), 1), far_legs=('ik', (26, G), 1))
    return p
anim('cat_cow', 3000, [cat(0), cat(1)])
def childs(t):
    hip = (28, 72)
    return build(hip, 90 + 4, head=105, arms=('ik', (82 + 4 * t, G), 1), far_arms=('ik', (84 + 4 * t, G), 1),
                 legs=('ik', (22, G), 1), far_legs=('ik', (20, G), 1), neckext=-2) if False else \
        build((26, 70 + 2 * t), 82, head=95, arms=('ik', (84 + 3 * t, G), 1), far_arms=('ik', (86 + 3 * t, G), 1),
              legs=('ik', (18, G), 1), far_legs=('ik', (17, G), 1))
anim('childs_pose', 3600, [childs(0), childs(1)])
def cobra(t):
    hip = (28, G - 5)
    sh_h = 14 + 22 * t
    ang = math.degrees(math.atan2(24 * 0.8, -24 * 0.0))  # placeholder
    nx = hip[0] + math.sqrt(max(1, 24 ** 2 - (sh_h - 0) ** 2)) ; ny = G - 5 - sh_h + 5
    a = math.degrees(math.atan2(nx - hip[0], ny - hip[1]))
    return build(hip, a, head=a - 25 * t - 5, arms=('ik', (nx + 2, G - 1), -1), far_arms=('ik', (nx + 4, G - 1), -1),
                 legs=('a', -90, -90), far_legs=('a', -92, -92))
anim('cobra', 3000, [cobra(0), cobra(1)])
def thor(t):
    p = quad(0, 0)
    if t:
        sh = p[1]
        p[3], p[4] = ik(sh, (sh[0] + 6, sh[1] - 30), L['ua'], L['fa'], 1)
        p[0] = (p[0][0] + 2, p[0][1] - 3)
    return p
anim('thoracic_rotation', 2800, [thor(0), thor(1)])

# ---------------- upper body standing ----------------
def vp(t, fx=45):  # overhead press
    arms = ('a', 150, 20) if t == 0 else ('a', 178, 178)
    far = ('a', 150, 20) if t == 0 else ('a', 178, 178)
    return stand(fx, arms=arms, far_arms=far)
anim('press', 2000, [vp(0), vp(1)], weights=True)
anim('press_band', 2000, [vp(0), vp(1)], band=True)
def curl(t, fx=45):
    arms = ('a', 5, 5) if t == 0 else ('a', 8, 155)
    return stand(fx, arms=arms, far_arms=arms)
anim('curl', 2000, [curl(0), curl(1)], weights=True)
anim('curl_band', 2000, [curl(0), curl(1)], band=True)
def raise_(t, fx=45):
    arms = ('a', 5, 5) if t == 0 else ('a', 92, 90)
    return stand(fx, arms=arms, far_arms=arms)
anim('raise', 2000, [raise_(0), raise_(1)], weights=True)
def calf(t, fx=45):
    p = stand(fx)
    if t:
        p = [(x, y - 5) for x, y in p]
        p[6] = (p[6][0] + 3, p[6][1] + 3); p[10] = (p[10][0] + 3, p[10][1] + 3)
    return p
anim('calf_raise', 1600, [calf(0), calf(1)])
def row(t, fx=45):
    # bent over, arm pulls
    base = hinge_pose(0.85, fx, arms=None)
    sh = build((fx - 12, 52), 180 - 72, head=180 - 72 + 8, arms=('ik', (fx + 4 - 12 * 0, 63), 1), far_arms=('ik', (fx + 6, 66), 1),
               legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 2, G), 1))
    pulled = build((fx - 12, 52), 180 - 72, head=180 - 72 + 8, arms=('ik', (fx - 12 - 6, 52 - 2), -1), far_arms=('ik', (fx + 6, 66), 1),
                   legs=('ik', (fx, G), 1), far_legs=('ik', (fx - 2, G), 1))
    return sh if t == 0 else pulled
anim('row', 2000, [row(0), row(1)], weights=True)
anim('row_band', 2000, [row(0), row(1)], band=True)
def pullup(t):
    bar_y = 14
    hx = 46
    if t == 0:
        sh = (hx - 2, bar_y + 24)
    else:
        sh = (hx - 2, bar_y + 6)
    hip = (sh[0] - 3, sh[1] + 24)
    ang = 180 - math.degrees(math.atan2(0, 1)) 
    return build(hip, 178, head=178, arms=('ik', (hx, bar_y), -1 if t else 1), far_arms=('ik', (hx + 1, bar_y), -1 if t else 1),
                 legs=('a', 8, -12), far_legs=('a', 4, -16)) if False else \
        [  # explicit
        (sh[0] + 2, sh[1] - 11), sh, hip, ik(sh, (hx, bar_y), L['ua'], L['fa'], -1 if t else 1)[0], (hx, bar_y),
        (hip[0] + 4, hip[1] + 18), (hip[0] - 1, hip[1] + 37), ik(sh, (hx + 1, bar_y), L['ua'], L['fa'], -1 if t else 1)[0], (hx + 1, bar_y),
        (hip[0] + 6, hip[1] + 17), (hip[0] + 4, hip[1] + 37)]
anim('pull_up', 2400, [pullup(0), pullup(1)], lines=[(30, 14, 66, 14), (30, 14, 30, 6), (66, 14, 66, 6)])
anim('dead_hang', 3000, [pullup(0), [(x, y + 0.8) for x, y in pullup(0)]], lines=[(30, 14, 66, 14), (30, 14, 30, 6), (66, 14, 66, 6)])
def dip(t):
    bx = 30  # bench edge at x=30 (hands), body in front
    top = t == 0
    sh = (bx + 2, 52 if top else 66)
    hand = (bx, 44)  # hands on bench top y=44
    hip = (sh[0] + 4, sh[1] + 22 + (0 if top else 0))
    p = [
        (sh[0] - 3, sh[1] - 10), sh, hip,
        ik(sh, hand, L['ua'], L['fa'], 1)[0], hand,
        None, None, ik(sh, (hand[0] + 1, hand[1]), L['ua'], L['fa'], 1)[0], (hand[0] + 1, hand[1]), None, None]
    p[5], p[6] = ik(hip, (hip[0] + 38, G), L['th'], L['sh'], 1)
    p[9], p[10] = ik(hip, (hip[0] + 40, G), L['th'], L['sh'], 1)
    return p
anim('dip', 2000, [dip(0), dip(1)], lines=[(8, 44, 32, 44), (12, 44, 12, 90), (28, 44, 28, 90)])
def wallslide(t):
    p = stand(40, arms=('a', 120 - 0, 175) if t else ('a', 100, 100))
    return p
anim('wall_slide', 2400, [stand(46, arms=('a', 160, 175)), stand(46, arms=('a', 120, 140))], lines=[(72, 5, 72, 90)])
anim('pull_apart', 1800, [stand(45, arms=('a', 90, 90)), stand(45, arms=('a', 100, 130))], band=True)
anim('band_press', 1800, [stand(45, arms=('a', 100, 40)), stand(45, arms=('a', 90, 90))], band=True)
anim('band_pulldown', 2000, [stand(45, arms=('a', 170, 175)), stand(45, arms=('a', 120, 20))], band=True)

# ---------------- mobility ----------------
def reach(t):
    return stand(45, torso=180 - 8 * t, arms=('a', 170, 172) if t else ('a', 120, 150), far_arms=('a', 168, 170) if t else ('a', 118, 148))
anim('reach', 3000, [reach(0), reach(1)])
def foldp(t):
    if t == 0: return stand(45, arms=('a', 160, 170))
    hip = (40, 52)
    return build(hip, 180 - 140, head=180 - 150, arms=('a', 8, 4), legs=('ik', (45, G), 1), far_legs=('ik', (44, G), 1))
anim('fold', 3200, [foldp(0), foldp(1)])
def hipflex(t):
    fx = 45
    hip = (fx - 4, 56 + 8 * t)
    return build(hip, 180 - 3, arms=('a', 160, 170) if t else ('a', 40, 90), legs=('ik', (fx + 18, G), 1), far_legs=('ik', (fx - 26, G - 3 * t), -1))
anim('hip_flexor', 3200, [hipflex(0), hipflex(1)])
def calfs(t):
    # hands on wall at x=75, back leg straight
    hip = (47, 52)
    return build(hip, 180 - 12, arms=('ik', (72, 36), -1), far_arms=('ik', (73, 37), -1),
                 legs=('ik', (60, G), 1), far_legs=('ik', (26 - 4 * t, G), -1))
anim('calf_stretch', 3000, [calfs(0), calfs(1)], lines=[(75, 8, 75, 90)])
def armcircle(t):
    angs = [(110, 110), (180, 180), (250, 250), (180, 180)]
    a = angs[t]
    return stand(45, arms=('a', a[0], a[1]), far_arms=('a', a[0] + 8, a[1] + 8))
anim('arm_circles', 3200, [armcircle(0), armcircle(1), armcircle(2), armcircle(3)])
def anklec(t):
    p = stand(45, arms=('a', 15, 15))
    foot = p[5]
    return p
def ankle(t):
    hip = (45, 49)
    legs = ('a', 0, 0)
    far = ('a', 14, 10 + 40 * (1 if t else 0) - 10 * 0 + (0 if t else 40))
    p = build(hip, 180, arms=('a', 15, 15), legs=legs, far_legs=('a', 18, 40 if t else -10))
    return ground(p, 45, foot_idx=(6,))
anim('ankle_circles', 1600, [ankle(0), ankle(1)])
def chest(t):
    return stand(45, arms=('a', -80 - 8 * t, -100 - 8 * t) if True else None, far_arms=('a', -75, -95))
anim('chest_opener', 2800, [stand(45, arms=('a', 80, 80)), stand(45, torso=180 + 4, arms=('a', -100, -125), far_arms=('a', -95, -120))])
anim('shoulder_stretch', 3000, [stand(45, arms=('a', 95, 95)), stand(45, arms=('a', 85, 150), far_arms=('a', 120, 140))])
def tristretch(t):
    return stand(45, arms=('a', 178, -30 + 0) if False else ('a', 178, 40 + 120 * (1 - t)), far_arms=('a', 110, 130)) 
anim('triceps_stretch', 3000, [stand(45, arms=('a', 178, 200), far_arms=('a', 5, 5)), stand(45, arms=('a', 170, 300), far_arms=('a', 100, 150))])
anim('neck_roll', 3200, [stand(45, head=-155), stand(45, head=180), stand(45, head=155), stand(45, head=180)] if False else
     [stand(45, arms=('a', 5, 5), head=200), stand(45, arms=('a', 5, 5), head=180), stand(45, arms=('a', 5, 5), head=160), stand(45, arms=('a', 5, 5), head=180)])
def quadst(t):
    fx = 45
    hip = (fx, 51)
    legs = ('a', 0, 0)
    far = ('a', -8 * t, 160) if t else ('a', 0, 0)
    p = build(hip, 180, arms=('ik', (70, 40), -1) if False else ('a', 30, 60), legs=legs, far_legs=('a', -10, -170) if t else ('a', 0, 0))
    return ground(p, 45, foot_idx=(6,))
anim('quad_stretch', 3200, [quadst(0), quadst(1)])
def seatedfold(t):
    hip = (36, G - 3)
    ang = 180 - (0 if t == 0 else 75)
    return build(hip, 180 if t == 0 else 180 - 70, head=None, arms=('a', 100 if t == 0 else 80, 100 if t == 0 else 85), far_arms=('a', 102, 100),
                 legs=('a', 90, 90), far_legs=('a', 88, 88))
anim('seated_fold', 3200, [seatedfold(0), seatedfold(1)])
def worlds(t):
    fx = 45
    hip = (fx - 2, 62)
    legs = ('ik', (fx + 18, G), 1); far = ('ik', (fx - 22, G - 2), -1)
    if t == 0:
        return build(hip, 180 - 55, head=180 - 70, arms=('ik', (fx + 8, G), 1), far_arms=('ik', (fx + 10, G), 1), legs=legs, far_legs=far)
    return build(hip, 180 - 55, head=180 - 70, arms=('ik', (fx + 8, G), 1), far_arms=('a', 180, 180), legs=legs, far_legs=far)
anim('worlds_greatest', 3000, [worlds(0), worlds(1)])
anim('mob_generic', 3000, [reach(0), reach(1)])

# breathing - special (not a figure)
anim('breath', 4000, [[(0, 0)] * 11], kind='breath')

if __name__ == '__main__':
    pass

# ---------------- fixes ----------------
def jack(open_):
    if not open_:
        p = build((50, 51), 180, arms=('a', -10, -4), far_arms=('a', 10, 4), legs=('a', -2, 0), far_legs=('a', 2, 0))
        return ground(p, None)
    p = build((50, 51), 180, arms=('a', -135, -150), far_arms=('a', 135, 150), legs=('a', -22, -18), far_legs=('a', 22, 18))
    return [(x, y - 5) for x, y in ground(p, None)]
anim('jumping_jack', 1000, [jack(False), jack(True)])
anim('step_jack', 1400, [jack(False), jack(True)])

def dip(t):
    top = t == 0
    hip = (37, 52 if top else 66)
    neck = (hip[0] - 3.3, hip[1] - 23.8)
    hand = (31, 51)
    p = build(hip, 188, head=190, arms=('ik', hand, -1), far_arms=('ik', (hand[0] + 1.5, hand[1]), -1),
              legs=('ik', (hip[0] + (8 if top else 26), G), 1), far_legs=('ik', (hip[0] + (9 if top else 28), G), 1))
    return p
anim('dip', 2000, [dip(0), dip(1)], lines=[(6, 51, 33, 51), (10, 51, 10, 90), (30, 53, 30, 90)])

def kpush(t):
    top = t == 0
    tx = 14
    a = math.radians(33 if top else 11)
    ux, uy = math.cos(a), -math.sin(a)
    hip = (tx + 20 * ux, G + 20 * uy)
    ang = math.degrees(math.atan2(ux, uy))
    hx = tx + 44 * math.cos(math.radians(33))
    return build(hip, ang, head=ang - 10, arms=('ik', (hx, G), -1), far_arms=('ik', (hx + 2, G), -1),
                 legs=('a', -118, -118), far_legs=('a', -118, -118)) if False else \
        _kp(tx, hip, ang, hx)
def _kp(tx, hip, ang, hx):
    p = build(hip, ang, head=ang - 10, arms=('ik', (hx, G), -1), far_arms=('ik', (hx + 2, G), -1), legs=('a', 0, 0), far_legs=('a', 0, 0))
    knee = (tx, G)
    foot = (tx - 17, G - 10)
    p[5], p[6] = knee, foot
    p[9], p[10] = (knee[0] + 1, knee[1]), (foot[0] + 1, foot[1])
    # thigh from hip to knee is the straight 20 line already (hip is 20 from knee)
    return p
anim('knee_push_up', 2000, [kpush(0), kpush(1)])

def knee_plank2(b=0):
    return kpush(0 if b == 0 else 1)
anim('knee_plank', 2400, [_kp(14, (14 + 20 * math.cos(math.radians(14)), G - 20 * math.sin(math.radians(14))), math.degrees(math.atan2(math.cos(math.radians(14)), -math.sin(math.radians(14)))), 14 + 44 * math.cos(math.radians(14))),
                        _kp(14, (14 + 20 * math.cos(math.radians(16)), G - 20 * math.sin(math.radians(16))), math.degrees(math.atan2(math.cos(math.radians(16)), -math.sin(math.radians(16)))), 14 + 44 * math.cos(math.radians(14)))])

# ---------------- extras ----------------
def fpress(t):
    arms = ('a', 125, 178) if t == 0 else ('a', 178, 178)
    return build((62, G - 3), -90, head=-92, arms=arms, far_arms=arms, legs=('a', 135, 45), far_legs=('a', 130, 45))
anim('floor_press', 2000, [fpress(0), fpress(1)], weights=True)
def jsq(t):
    if t == 0: return squat_pose(0.85, arms=('a', -50, -50))
    p = stand(45, arms=('a', 170, 175), far_arms=('a', 160, 170))
    return [(x, y - 12) for x, y in p]
anim('jump_squat', 1400, [jsq(0), jsq(1)])
def stepup(t):
    sx = 60
    if t == 0:
        hip = (40, 51)
        return build(hip, 180, arms=('a', 10, 10), legs=('ik', (40, G), 1), far_legs=('ik', (sx, G - 18), 1))
    hip = (50, 51 - 18)
    return build(hip, 180, arms=('a', 10, 10), legs=('ik', (sx, G - 18), 1), far_legs=('ik', (44, G - 6), -1))
anim('step_up', 2000, [stepup(0), stepup(1)], lines=[(52, G - 18, 74, G - 18), (54, G - 18, 54, G), (72, G - 18, 72, G)])

# ---------------- gym equipment ----------------
anim('barbell_squat', 2400, [squat_pose(0, arms=('a', 80, 175)), squat_pose(1, arms=('a', 80, 175), lean=35)], weights=True)
def bench(t):
    arms = ('a', 125, 178) if t == 0 else ('a', 178, 178)
    hip = (62, G - 11)
    return build(hip, -90, head=-92, arms=arms, far_arms=arms, legs=('ik', (84, G), 1), far_legs=('ik', (86, G), 1))
anim('bench_press', 2200, [bench(0), bench(1)], weights=True, lines=[(22, G - 8, 74, G - 8), (26, G - 8, 26, G), (70, G - 8, 70, G)])
def kb(t):
    if t == 0:
        return hinge_pose(0.9, arms=('a', 25, 25))
    return stand(45, arms=('a', 95, 95))
anim('kb_swing', 1500, [kb(0), kb(1)], weights=True)
def walkw(t):
    return walk(t)
anim('walk_weighted', 1200, [walk(0), walk(1)], weights=True)
anim('pushdown', 1800, [stand(45, arms=('a', 15, 110), far_arms=('a', 15, 110)), stand(45, arms=('a', 5, 5), far_arms=('a', 5, 5))], band=True)
def legpress(t):
    hip = (26, 74)
    foot = (46, 62) if t == 0 else (59, 42)
    return build(hip, -128, head=-135, arms=('a', 60, 60), far_arms=('a', 62, 62),
                 legs=('ik', foot, -1), far_legs=('ik', (foot[0] + 1, foot[1] + 1), -1))
anim('leg_press', 2400, [legpress(0), legpress(1)], lines=[(6, 86, 34, 62), (8, 90, 36, 90)])
def legext(t):
    hip = (30, 62)
    return build(hip, 180, arms=('a', 60, 60), far_arms=('a', 62, 62), legs=('a', 90, 0 if t == 0 else 90), far_legs=('a', 88, 0 if t == 0 else 88))
anim('leg_extension', 2200, [legext(0), legext(1)], lines=[(14, 62, 42, 62), (14, 30, 14, 62)])
def legcurl(t):
    hip = (34, G - 8)
    return build(hip, -90, head=-92, arms=('a', -90, -90), far_arms=('a', -92, -92), legs=('a', 90, 90 if t == 0 else 180 - 20), far_legs=('a', 88, 88 if t == 0 else 160))
anim('leg_curl', 2200, [legcurl(0), legcurl(1)], lines=[(10, G - 3, 70, G - 3)])

# ---------------- abs and fat-burn extras ----------------
def vup(t):
    hip = (50, G - 3)
    if t == 0:
        return build(hip, -90, head=-92, arms=('a', -95, -95), far_arms=('a', -97, -97), legs=('a', 90, 90), far_legs=('a', 88, 88))
    return build(hip, -128, head=-120, arms=('a', 100, 118), far_arms=('a', 98, 116), legs=('a', 128, 128), far_legs=('a', 126, 126))
anim('v_up', 2200, [vup(0), vup(1)])

def twist(t):
    hip = (46, G - 3)
    arms = ('a', 70, 105) if t == 0 else ('a', 118, 100)
    return build(hip, -148, head=-150, arms=arms, far_arms=arms,
                 legs=('a', 120, 60), far_legs=('a', 118, 58))
anim('russian_twist', 1800, [twist(0), twist(1)])

def boat(t):
    hip = (46, G - 3)
    return build(hip, -146 - 3 * t, head=-148, arms=('a', 95, 95), far_arms=('a', 97, 97),
                 legs=('a', 126 - 2 * t, 126 - 2 * t), far_legs=('a', 124, 124))
anim('boat_hold', 2600, [boat(0), boat(1)])

def knee_crunch(t):
    if t == 0:
        return stand(45, arms=('a', 172, 172), far_arms=('a', 168, 168))
    hip = (45, 51)
    p = build(hip, 180 - 14, head=170, arms=('a', 70, 40), far_arms=('a', 68, 38),
              legs=('a', 0, 0), far_legs=('a', 92, 8))
    return [(x, y + (G - p[6][1])) for x, y in p]
anim('standing_knee_crunch', 1600, [knee_crunch(0), knee_crunch(1)])

def hang(t, straight=False):
    bar_y = 4
    hip = (46, bar_y + 49)
    if t == 0:
        legs = ('a', 3, 0); far = ('a', 1, -2)
    else:
        legs = ('a', 88, 88) if straight else ('a', 88, 8)
        far = ('a', 86, 86) if straight else ('a', 86, 6)
    return build(hip, 178, head=178, arms=('ik', (46, bar_y), 1), far_arms=('ik', (47, bar_y), 1), legs=legs, far_legs=far)
anim('hanging_knee_raise', 2200, [hang(0), hang(1)], lines=[(30, 4, 66, 4), (30, 4, 30, 12), (66, 4, 66, 12)])
anim('hanging_leg_raise', 2600, [hang(0), hang(1, True)], lines=[(30, 4, 66, 4), (30, 4, 30, 12), (66, 4, 66, 12)])
