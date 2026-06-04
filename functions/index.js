require('dotenv').config({ path: require('path').join(__dirname, '.env') });
const admin = require('firebase-admin');

if (!admin.apps.length) {
  admin.initializeApp();
}

const { aggregateDailySales } = require('./aggregateDailySales');
const { checkRetrainingQueue } = require('./checkRetrainingQueue');
const { fetchDailyPredictions } = require('./fetchDailyPredictions');
const { cancelExpiredListings } = require('./cancelExpiredListings');

exports.aggregateDailySales = aggregateDailySales;
exports.checkRetrainingQueue = checkRetrainingQueue;
exports.fetchDailyPredictions = fetchDailyPredictions;
exports.cancelExpiredListings = cancelExpiredListings;
