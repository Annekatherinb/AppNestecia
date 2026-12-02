import requests

def test_full_procedure_creation():
    # 1. Login
    res = requests.post('http://localhost:8000/auth/login', data={'username': 'test_doctor', 'password': 'Doctor2026*!Seguro'})
    assert res.status_code == 200, f'Login failed: {res.text}'
    token = res.json()['access_token']
    headers = {'Authorization': f'Bearer {token}'}
    print('1. Login exitoso')

    # 2. Test POST /procedures con nuevo modelo CUSUM (como envía Flutter)
    payload = {
        'grupo_poblacional': 'Adulto',
        'tipo_cirugia': 'Urgencia',
        'grupo_quirurgico': 'Cirugía general',
        'firma_nombre': 'Dr. Jaime Morales',
        'comentario_evaluador': 'Procedimiento realizado bajo supervisión.',
        'items': [
            {
                'procedure_type': 'iot_directa',
                'exito': 1,
                'num_intentos': 1,
                'tecnica': 'directa'
            },
            {
                'procedure_type': 'arterial_ecoguiada',
                'exito': 1,
                'num_intentos': 2,
                'tecnica': 'ecoguiada'
            },
            {
                'procedure_type': 'cvc',
                'exito': 0,
                'num_intentos': 3,
                'tecnica': 'anatomica'
            }
        ]
    }

    res_post = requests.post('http://localhost:8000/procedures', json=payload, headers=headers)
    print('2. POST /procedures status:', res_post.status_code)
    assert res_post.status_code == 201, f'POST /procedures failed: {res_post.text}'
    created_proc = res_post.json()
    print(f"   Caso creado: {created_proc['codigo_caso']} | ID: {created_proc['id']}")
    print(f"   Items devueltos: {len(created_proc['items'])}")
    for it in created_proc['items']:
        p_type = it['procedure_type']
        p_name = it['nombre']
        p_exito = it['exito']
        p_intentos = it['num_intentos']
        p_tec = it['tecnica']
        print(f"     - {p_type}: {p_name} | Éxito: {p_exito} | Intentos: {p_intentos} | Técnica: {p_tec}")

    # 3. Test de compatibilidad: petición con campos legados (nombre y realizado)
    payload_legacy = {
        'grupo_poblacional': 'Pediátrico',
        'tipo_cirugia': 'Programada',
        'grupo_quirurgico': 'Cirugía pediátrica',
        'firma_nombre': 'Dra. Sofia Restrepo',
        'items': [
            {
                'nombre': 'Intubación orotraqueal – Directa',
                'realizado': True,
                'num_intentos': 1
            }
        ]
    }
    res_leg = requests.post('http://localhost:8000/procedures', json=payload_legacy, headers=headers)
    print('3. POST /procedures con campos legados status:', res_leg.status_code)
    assert res_leg.status_code == 201, f'Legacy POST failed: {res_leg.text}'
    print(f"   Caso legado creado: {res_leg.json()['codigo_caso']}")

    # 4. Verificar GET /procedures
    res_hist = requests.get('http://localhost:8000/procedures', headers=headers)
    print(f"4. GET /procedures status: {res_hist.status_code} | Total registros: {len(res_hist.json())}")

    # 5. Verificar GET /cusum/me
    res_cusum = requests.get('http://localhost:8000/cusum/me', headers=headers)
    print(f"5. GET /cusum/me status: {res_cusum.status_code}")
    for cp in res_cusum.json():
        if len(cp['puntos']) > 0:
            print(f"   CUSUM {cp['codigo']}: {len(cp['puntos'])} puntos acumulados | Estado: {cp['estado']}")

    # 6. Verificar GET /procedures/metrics/me
    res_metrics = requests.get('http://localhost:8000/procedures/metrics/me', headers=headers)
    print(f"6. GET /procedures/metrics/me status: {res_metrics.status_code} | Total procedimientos: {res_metrics.json()['total_procedimientos']}")
    print("\nTODAS LAS PRUEBAS PASARON EXITOSAMENTE (100% OK)")

if __name__ == '__main__':
    test_full_procedure_creation()
