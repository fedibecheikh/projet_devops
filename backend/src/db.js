const { Pool } = require('pg');

const pool = new Pool({
  connectionString: process.env.DATABASE_URL || 'postgres://postgres:postgres@db:5432/absence_manager',
});

async function initDb() {
  await pool.query('SELECT 1');
}

async function checkDb() {
  await pool.query('SELECT 1');
}

module.exports = { pool, initDb, checkDb };
