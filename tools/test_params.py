import math
import json
import os

with open('excel_extracted.json', 'r', encoding='utf-8') as f:
    excel_data = json.load(f)

def calc_params(p0, p1, alpha=0.1, beta=0.1):
    if p0 is None or p1 is None or p0 >= p1:
        return None
    P = math.log(p1 / p0)
    Q = math.log((1 - p0) / (1 - p1))
    s = Q / (P + Q)
    a = math.log((1 - beta) / alpha)
    b = math.log((1 - alpha) / beta)
    h1 = a / (P + Q)
    h0 = -b / (P + Q)
    return {
        'p_logit': round(P, 6),
        'q_logit': round(Q, 6),
        's': round(s, 6),
        'h0': round(h0, 6),
        'h1': round(h1, 6),
    }

print("Checking calculations against Excel:")
for k, v in excel_data.items():
    if v['p0'] and v['p1'] and v['p0'] < v['p1']:
        res = calc_params(v['p0'], v['p1'], v['alpha'], v['beta'])
        print(f"  {k}: s={res['s']} (Excel: {round(v['s_excel'], 6)}), h0={res['h0']} (Excel: {round(v['h0_excel'], 6)})")
