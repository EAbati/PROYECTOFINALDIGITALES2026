import math
import random

# Tabla arctan(2^-i) exacta en Q8.16 (idéntica a rom_data.txt)
ROM_ARCTAN = [
    0x2D0000, 0x1A90A7, 0x0E0947, 0x072001,
    0x03938B, 0x01CA38, 0x00E52A, 0x007297,
    0x00394C, 0x001CA6, 0x000E53, 0x000729,
    0x000395, 0x0001CA, 0x0000E5, 0x000073
]

ANG_90  = 0x005A0000
ANG_180 = 0x00B40000
ANG_270 = 0x010E0000
ANG_360 = 0x01680000

def to_signed32(val):
    val &= 0xFFFFFFFF
    return val - 0x100000000 if val & 0x80000000 else val

def arithmetic_shift_right(val, shift):
    return val >> shift

def cordic_hw_model(z_full_q16_16):
    # 1. angle_cuadrant
    z_full = to_signed32(z_full_q16_16)
    if z_full >= ANG_360 or z_full <= -ANG_360:
        # Módulo estilo C/Verilog (conserva signo del dividendo)
        rem = abs(z_full) % ANG_360
        z_temp = -rem if z_full < 0 else rem
    else:
        z_temp = z_full

    z_360 = z_temp + ANG_360 if z_temp < 0 else z_temp

    if z_360 < ANG_90:
        cos_sig, sen_sig, z_90 = 0, 0, z_360
    elif z_360 < ANG_180:
        cos_sig, sen_sig, z_90 = 1, 0, ANG_180 - z_360
    elif z_360 < ANG_270:
        cos_sig, sen_sig, z_90 = 1, 1, z_360 - ANG_180
    else:
        cos_sig, sen_sig, z_90 = 0, 1, ANG_360 - z_360

    # 2. fsmcordic (16 iteraciones bit-exactas)
    x = 0x009B75
    y = 0
    z = z_90
    for i in range(16):
        d_sig = 1 if z < 0 else 0
        if d_sig:
            x_next = x + arithmetic_shift_right(y, i)
            y_next = y - arithmetic_shift_right(x, i)
            z_next = z + ROM_ARCTAN[i]
        else:
            x_next = x - arithmetic_shift_right(y, i)
            y_next = y + arithmetic_shift_right(x, i)
            z_next = z - ROM_ARCTAN[i]
        x, y, z = x_next, y_next, z_next

    # 3. Separador de enteros y decimales (sin +32768, idéntico a separador_decimales.v)
    def split_q8_16(val):
        mag = abs(val)
        ent = (mag >> 16) & 0xFF
        frac = mag & 0xFFFF
        dec = (frac * 100000) >> 16
        return ent, dec

    x_int, x_dec = split_q8_16(x)
    y_int, y_dec = split_q8_16(y)

    return (x & 0xFFFFFF, y & 0xFFFFFF, cos_sig, sen_sig, x_int, x_dec, y_int, y_dec)

def main():
    random.seed(2026)
    # Casos clave de frontera + ángulos negativos + >360° + decimales en Q16.16
    test_angles_deg = [
        0.0, 30.0, 45.0, 60.0, 90.0,
        120.0, 135.0, 150.0, 180.0,
        210.0, 225.0, 240.0, 270.0,
        300.0, 315.0, 330.0, 360.0,
        -30.0, -45.5, -135.25, 405.75, -750.5
    ]
    # Agregar 28 ángulos aleatorios en [-720°, +720°] con decimales
    for _ in range(28):
        test_angles_deg.append(random.uniform(-720.0, 720.0))

    with open("inputs.hex", "w") as f_in, open("golden.hex", "w") as f_out:
        for deg in test_angles_deg:
            z_q16_16 = int(round(deg * 65536.0)) & 0xFFFFFFFF
            x_hex, y_hex, c_sig, s_sig, x_i, x_d, y_i, y_d = cordic_hw_model(z_q16_16)
            f_in.write(f"{z_q16_16:08x}\n")
            f_out.write(f"{x_hex:06x} {y_hex:06x} {c_sig:01x} {s_sig:01x} {x_i:02x} {x_d:05x} {y_i:02x} {y_d:05x}\n")

    print(f"Generados {len(test_angles_deg)} vectores en inputs.hex y golden.hex")

if _name_ == "_main_":
    main()
