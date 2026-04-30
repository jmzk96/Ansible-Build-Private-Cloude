use imbiss;
CREATE TABLE IF NOT EXISTS speisekarte(
        nummer int,
        name text,
        beschreibung text,
        preis float,
        extra text,
        PRIMARY KEY(nummer)
);

INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(1, 'Döner', 'Dönerfleisch in Teigtasche mit Salat und Zaziki', 4.00, 'Käse');
INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(2, 'Dönerteller', 'Dönerfleisch mit Salat und Pommes', 6.00, 'Pommes, Zaziki');
INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(3, 'Gemischter Salat', 'Salat, Tomaten, Gurken, Zwieblen, Dressing', 5.00, 'Peperoni, Oliven');
INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(4, 'Dönerpizza 24cm', 'Pizza mit Dönerfleisch und Zwiebeln', 5.00, 'Knoblauchsosse');
INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(5, 'Dönerpizza 28cm', 'Pizza mit Dönerfleisch und Zwiebeln', 6.50, 'Knoblauchsosse');
INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(6, 'Pizza Deluxe 24cm', 'Vollkornteig, Tomatensosse, Büffelmozzarella, Basilikum', 6.50, 'Edelsalami');
INSERT INTO speisekarte(nummer, name, beschreibung, preis, extra) VALUES(6, 'Pizza Deluxe 28cm', 'Vollkornteig, Tomatensosse, Büffelmozzarella, Basilikum', 8.50, 'Edelsalami');

