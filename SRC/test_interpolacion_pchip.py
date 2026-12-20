import tempfile
import unittest
from pathlib import Path

from interpolacion_pchip import (
    banda,
    cargar_curvas,
    interpolar,
    interpolar_entre_curvas,
)


class InterpolacionPchipTests(unittest.TestCase):
    def setUp(self):
        self.directorio = tempfile.TemporaryDirectory()
        self.csv_path = Path(self.directorio.name) / "nodos.csv"
        self.csv_path.write_text(
            "curva (la/ln),x,y\n"
            "1/2,2,0\n"
            "1/2,0,0\n"
            "1/2,1,1\n"
            "2,0,10\n"
            "2,2,14\n",
            encoding="utf-8",
        )
        self.curvas = cargar_curvas(self.csv_path)

    def tearDown(self):
        self.directorio.cleanup()

    def test_orders_nodes_and_interpolates_scalar_and_sequence(self):
        self.assertAlmostEqual(interpolar(self.curvas, "1/2", 1), 1)
        self.assertAlmostEqual(interpolar(self.curvas, "1/2", 0.5), 0.75)
        valores = interpolar(self.curvas, "1/2", [0, 1, 2])
        self.assertEqual(valores, [0.0, 1.0, 0.0])

    def test_returns_requested_band_around_value(self):
        inferior, valor, superior = banda(self.curvas, "2", 0.8)
        self.assertAlmostEqual(valor, 11.6)
        self.assertAlmostEqual(valor - inferior, 0.0005)
        self.assertAlmostEqual(superior - valor, 0.0005)

    def test_clamps_x_outside_curve_domain_to_nearest_endpoint(self):
        self.assertEqual(interpolar(self.curvas, "2", -0.1), 10.0)
        self.assertEqual(interpolar(self.curvas, "2", 2.1), 14.0)
        self.assertEqual(
            interpolar(self.curvas, "2", [-0.1, 0, 2, 2.1]),
            [10.0, 10.0, 14.0, 14.0],
        )

    def test_rejects_duplicate_x_values(self):
        self.csv_path.write_text(
            "curva (la/ln),x,y\n1/2,0,1\n1/2,0,2\n",
            encoding="utf-8",
        )
        with self.assertRaisesRegex(ValueError, "duplicados"):
            cargar_curvas(self.csv_path)

    def test_accepts_semicolon_delimiter(self):
        self.csv_path.write_text(
            "curva (la/ln);x;y\n1/2;0;2\n1/2;1;4\n",
            encoding="utf-8",
        )
        curvas = cargar_curvas(self.csv_path)
        self.assertAlmostEqual(interpolar(curvas, "1/2", 0.5), 3)

    def test_interpolates_between_neighboring_ratio_curves(self):
        self.csv_path.write_text(
            "curva (la/ln),x,y\n"
            "1/2,0,0\n1/2,2,2\n"
            "1,0,10\n1,2,14\n",
            encoding="utf-8",
        )
        curvas = cargar_curvas(self.csv_path)

        self.assertAlmostEqual(
            interpolar_entre_curvas(curvas, "3/4", 1),
            6.5,
        )
        self.assertAlmostEqual(
            interpolar_entre_curvas(curvas, 0.75, 1),
            6.5,
        )

    def test_interpolates_multiple_x_values_between_curves(self):
        self.csv_path.write_text(
            "curva (la/ln),x,y\n"
            "1/2,0,0\n1/2,2,2\n"
            "1,0,10\n1,2,14\n",
            encoding="utf-8",
        )
        curvas = cargar_curvas(self.csv_path)
        valores = interpolar_entre_curvas(curvas, "3/4", [0, 1, 2])
        self.assertEqual(valores, [5.0, 6.5, 8.0])

    def test_interpolates_x_generator_between_curves(self):
        self.csv_path.write_text(
            "curva (la/ln),x,y\n"
            "1/2,0,0\n1/2,2,2\n"
            "1,0,10\n1,2,14\n",
            encoding="utf-8",
        )
        curvas = cargar_curvas(self.csv_path)
        valores = interpolar_entre_curvas(
            curvas, "3/4", (x for x in [0, 1, 2])
        )
        self.assertEqual(valores, [5.0, 6.5, 8.0])

    def test_rejects_ratio_outside_available_curves(self):
        with self.assertRaisesRegex(ValueError, "no se extrapola"):
            interpolar_entre_curvas(self.curvas, "1/4", 1)

    def test_clamps_x_to_each_neighbor_curve_domain(self):
        self.csv_path.write_text(
            "curva (la/ln),x,y\n"
            "1/2,0,0\n1/2,1,1\n"
            "1,0,10\n1,2,14\n",
            encoding="utf-8",
        )
        curvas = cargar_curvas(self.csv_path)
        self.assertAlmostEqual(
            interpolar_entre_curvas(curvas, "3/4", 1.5),
            7.0,
        )


if __name__ == "__main__":
    unittest.main()
