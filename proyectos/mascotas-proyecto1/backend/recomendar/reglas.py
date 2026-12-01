NIVELES = ("leve", "normal", "prioritaria", "urgente")


# Cada regla recibe el caso y devuelve el nivel MÍNIMO que exige, o None si no aplica.
# Las reglas de seguridad mandan sobre el modelo: nunca se puede quedar por debajo.
def sangrado_o_convulsion(caso):
    if caso["sangrado_convulsion"]:
        return "urgente", "sangrado o convulsión"


def dificultad_para_respirar(caso):
    if caso["sintoma"] == "dificultad_respirar":
        return "urgente", "dificultad para respirar"


def cria_con_vomito_o_diarrea(caso):
    if caso["edad_meses"] < 4 and caso["sintoma"] in ("vomito", "diarrea") and caso["horas_sintoma"] > 12:
        return "prioritaria", "cría con vómito o diarrea por más de 12 horas"


def sin_comer_ni_beber(caso):
    if not caso["come_y_toma"] and caso["horas_sintoma"] > 24:
        return "prioritaria", "más de 24 horas sin comer ni tomar agua"


REGLAS = [sangrado_o_convulsion, dificultad_para_respirar, cria_con_vomito_o_diarrea, sin_comer_ni_beber]


def nivel_minimo(caso):
    """Devuelve el nivel mínimo que exigen las reglas y las razones que aplicaron."""
    minimo = "leve"
    razones = []
    for regla in REGLAS:
        resultado = regla(caso)
        if resultado is None:
            continue
        nivel, razon = resultado
        razones.append(razon)
        if NIVELES.index(nivel) > NIVELES.index(minimo):
            minimo = nivel
    return minimo, razones
