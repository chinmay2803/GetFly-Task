const mongoose = require('mongoose');
const { env } = require('./env');

async function connectDB(uri = env.mongodbUri) {
  if (!uri) {
    throw new Error('MongoDB connection URI is not configured.');
  }
  mongoose.set('strictQuery', true);
  await mongoose.connect(uri);
  return mongoose.connection;
}

async function disconnectDB() {
  if (mongoose.connection.readyState !== 0) {
    await mongoose.disconnect();
  }
}

module.exports = {
  connectDB,
  disconnectDB,
};
