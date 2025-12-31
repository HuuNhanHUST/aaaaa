const Category = require('../models/Category');

// GET /api/categories - Get all categories
exports.getAllCategories = async (req, res) => {
  try {
    const categories = await Category.find();
    res.json(categories);
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error fetching categories',
      error: error.message
    });
  }
};

// POST /api/categories - Create category
exports.createCategory = async (req, res) => {
  try {
    const { name, color } = req.body;

    const newCategory = new Category({
      name,
      color: color || '0xFF4285F4'
    });

    await newCategory.save();

    res.status(201).json({
      success: true,
      message: 'Category created successfully',
      category: newCategory
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error creating category',
      error: error.message
    });
  }
};

// PUT /api/categories/:id - Update category
exports.updateCategory = async (req, res) => {
  try {
    const categoryId = req.params.id;
    const { name, color } = req.body;

    // Validate input
    if (!name || !color) {
      return res.status(400).json({
        success: false,
        message: 'Name and color are required'
      });
    }

    // Find and update category
    const updatedCategory = await Category.findByIdAndUpdate(
      categoryId,
      { name, color },
      { new: true, runValidators: true }
    );

    if (!updatedCategory) {
      return res.status(404).json({
        success: false,
        message: 'Category not found'
      });
    }

    res.json({
      success: true,
      message: 'Category updated successfully',
      category: updatedCategory
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error updating category',
      error: error.message
    });
  }
};

// DELETE /api/categories/:id - Delete category
exports.deleteCategory = async (req, res) => {
  try {
    const categoryId = req.params.id;

    // Delete the category
    const deletedCategory = await Category.findByIdAndDelete(categoryId);

    if (!deletedCategory) {
      return res.status(404).json({
        success: false,
        message: 'Category not found'
      });
    }

    res.json({
      success: true,
      message: 'Category deleted successfully',
      category: deletedCategory
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: 'Error deleting category',
      error: error.message
    });
  }
};
