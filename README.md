# TFG

TFG es un software de ingeniería orientado al diseño conceptual de lanzadores espaciales, capaz de dimensionar configuraciones multietapa y simular su desempeño en misiones orbitales o suborbitales.

## Objetivos específicos

* Definir una metodología de diseño basada en el enfoque de ingeniería de sistemas aplicado a lanzadores.
* Implementar un modelo de misión que permita calcular los requerimientos de ∆V.
* Desarrollar un modelo de staging para configuraciones multietapa.
* Implementar modelos de masas estructurales y de propelente.
* Modelar sistemas de propulsión mediante parámetros característicos (Isp, T/W, perfiles de empuje).
* Implementar diversos modelos de entorno (gravedad y atmósfera).
* Desarrollar un simulador de trayectoria basado en un modelo de 3 grados de libertad.
* Implementar estrategias de guiado (pitch program y gravity turn).
* Validar los resultados mediante la comparación con lanzadores reales o con casos de referencia.

## Geometría de tanques toroidales

Durante `sub_systems_calculation(Rocket)`, si el volumen de un tanque es menor o igual que
`pi**2 * Diameter**3 / 32`, se calcula su radio de sección circular con el método de la secante
y se asigna la superficie toroidal `2*pi**2*(Diameter - 2*r)*r`. Este límite es el volumen
máximo de un toroide anular, que ocurre para `r = Diameter/4`. Para volúmenes superiores se
conserva la selección esférica o cilíndrica existente.

## Interpolación PCHIP de nodos CSV

El CSV real está en `D:\Facu\TFG\interpolacion para el calculo de CN\` y usa
las columnas `curva (la/ln),x,y`. El cargador también acepta `grupo` en lugar de
`curva (la/ln)`; los grupos pueden repetirse y los nodos se ordenan por x.

```csv
curva (la/ln),x,y
1/2,0.0723,0.03986
1/2,0.0862,0.04026
1,0.1589,0.04257
```

Desde la carpeta `SRC`, ejecuta el siguiente código en Python o en un archivo `.py`:

```python
from interpolacion_pchip import (
    cargar_curvas,
    interpolar,
    interpolar_entre_curvas,
    banda,
)

curvas = cargar_curvas(
    r"..\..\interpolacion para el calculo de CN\nodos_interpolacion.csv"
)

y = interpolar(curvas, "1", 0.6)
ys = interpolar(curvas, "3", [0.7, 1.0, 1.5])
y_inf, y, y_sup = banda(curvas, "2", 0.8)  # banda predeterminada: ±0.0005

# Relación intermedia entre las curvas 1/2 y 1, por ejemplo 3/4:
y_intermedio = interpolar_entre_curvas(curvas, "3/4", 0.6)
```

Si un valor de x queda fuera del rango de su grupo, se usa el valor del extremo más
cercano de esa curva; no se extrapola. Las relaciones l_a/l_n fuera del rango de las
curvas disponibles siguen rechazándose. `interpolar` devuelve un número para un x
escalar y una lista para varios valores. `interpolar_entre_curvas` interpola primero
en x para las dos curvas vecinas y luego interpola linealmente entre sus valores
según la relación l_a/l_n solicitada.
