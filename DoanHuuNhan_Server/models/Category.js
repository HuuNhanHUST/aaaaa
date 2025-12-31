const mongoose = require('mongoose');

const categorySchema = new mongoose.Schema({
  name: {
    type: String,
    required: true
  },
  color: {
    type: String,
    default: '0xFF4285F4'
  }
});

module.exports = mongoose.model('Category', categorySchema);
