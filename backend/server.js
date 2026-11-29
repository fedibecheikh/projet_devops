const { app, initDb } = require('./src/app');

const PORT = Number(process.env.PORT || 5000);

initDb()
  .then(() => {
    app.listen(PORT, () => {
      console.log(`[OK] API AbsenceManager démarrée sur le port ${PORT}`);
    });
  })
  .catch((err) => {
    console.error('[ERREUR] Impossible d\'initialiser la base de données:', err.message);
    process.exit(1);
  });
