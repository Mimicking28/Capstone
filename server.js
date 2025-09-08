const express = require("express");
const bodyParser = require("body-parser");
const cors = require("cors");
const { Pool } = require("pg");

const app = express();
const port = 5000;

// ========================
// Middleware
// ========================
app.use(cors());
app.use(bodyParser.json());

// ========================
// PostgreSQL Connection
// ========================
const pool = new Pool({
  user: "postgres",      // change if different
  host: "localhost",
  database: "hydrohub",  // change if your DB name is different
  password: "12345",      // change to your password
  port: 5432,
});

// ========================
// ROUTES
// ========================

// ✅ Add stock (refilled / discarded)
app.post("/stocks", async (req, res) => {
  try {
    const { water_type, size, amount, stock_type, date, reason } = req.body;

    const result = await pool.query(
      `INSERT INTO stocks (water_type, size, amount, stock_type, date, reason)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [water_type, size, amount, stock_type, date, reason || null]
    );

    res.status(201).json(result.rows[0]);
  } catch (err) {
    console.error("Error inserting stock:", err.message);
    res.status(500).json({ error: "Server error" });
  }
});

// ✅ Fetch all stocks
app.get("/stocks", async (req, res) => {
  try {
    const result = await pool.query("SELECT * FROM stocks ORDER BY date DESC");
    res.json(result.rows);
  } catch (err) {
    console.error("Error fetching stocks:", err.message);
    res.status(500).json({ error: "Server error" });
  }
});

// ✅ Update a stock entry
app.put("/stocks/:id", async (req, res) => {
  try {
    const { id } = req.params;
    const { water_type, size, amount, stock_type, date, reason } = req.body;

    const result = await pool.query(
      `UPDATE stocks
       SET water_type = $1, size = $2, amount = $3, stock_type = $4, date = $5, reason = $6
       WHERE id = $7
       RETURNING *`,
      [water_type, size, amount, stock_type, date, reason || null, id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: "Stock not found" });
    }

    res.json(result.rows[0]);
  } catch (err) {
    console.error("Error updating stock:", err.message);
    res.status(500).json({ error: "Server error" });
  }
});

// ✅ Delete stock
app.delete("/stocks/:id", async (req, res) => {
  try {
    const { id } = req.params;

    const result = await pool.query(
      "DELETE FROM stocks WHERE id = $1 RETURNING *",
      [id]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: "Stock not found" });
    }

    res.json({ message: "Stock deleted successfully" });
  } catch (err) {
    console.error("Error deleting stock:", err.message);
    res.status(500).json({ error: "Server error" });
  }
});

// ✅ Get available stock (refilled - discarded) with grouped query
app.post("/available_stock", async (req, res) => {
  try {
    const { water_type, size } = req.body;

    const result = await pool.query(
      `SELECT
         COALESCE(SUM(CASE WHEN stock_type = 'refilled' THEN amount ELSE 0 END), 0)
         - COALESCE(SUM(CASE WHEN stock_type = 'discarded' THEN amount ELSE 0 END), 0)
         AS available
       FROM stocks
       WHERE water_type = $1 AND size = $2`,
      [water_type, size]
    );

    const available = parseInt(result.rows[0].available);
    console.log(`✅ Available stock for ${water_type} (${size}): ${available}`);

    res.json({ available: available < 0 ? 0 : available });
  } catch (err) {
    console.error("Error fetching available stock:", err.message);
    res.status(500).json({ error: "Server error" });
  }
});

// ========================
// START SERVER
// ========================
app.listen(port, () => {
  console.log(`🚀 Server running on http://localhost:${port}`);
});
