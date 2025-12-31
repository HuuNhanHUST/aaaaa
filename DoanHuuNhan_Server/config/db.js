const mongoose = require('mongoose');

const MONGODB_URI = "mongodb+srv://nhansever9999_db_user:g5px01Jo2NJWZpP0@cluster0.vxfdhil.mongodb.net/DoanHuuNhan_2280602159?retryWrites=true&w=majority";

const connectDB = async () => {
  try {
    await mongoose.connect(MONGODB_URI);
    console.log('Connected to MongoDB: DoanHuuNhan_2280602159');
  } catch (error) {
    console.error('MongoDB connection error:', error);
    process.exit(1);
  }
};

module.exports = connectDB;
