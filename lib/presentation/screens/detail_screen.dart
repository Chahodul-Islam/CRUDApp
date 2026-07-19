import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/product_provider.dart';
import '../../data/model/product_model.dart';

class DetailScreen extends StatefulWidget {
  final Product? product;

  const DetailScreen({super.key, required this.product});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isEditing = false;
  bool _isSaving = false;

  late TextEditingController _titleController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _brandController;
  late TextEditingController _categoryController;

  // Holds either a network URL or a local file path picked from gallery
  String _imagePath = '';

  bool get isAddMode => widget.product == null;
  bool get _isLocalImage => _imagePath.isNotEmpty && !_imagePath.startsWith('http');

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _titleController = TextEditingController(text: p?.title ?? '');
    _descController = TextEditingController(text: p?.description ?? '');
    _priceController = TextEditingController(text: p?.price.toString() ?? '');
    _brandController = TextEditingController(text: p?.brand ?? '');
    _categoryController = TextEditingController(text: p?.category ?? '');
    _imagePath = p?.thumbnail ?? '';

    if (isAddMode) _isEditing = true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _brandController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) {
      setState(() => _imagePath = picked.path);
    }
  }

  Widget _buildImagePreview() {
    if (_imagePath.isEmpty) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Icon(Icons.add_photo_alternate_outlined, size: 50, color: Colors.grey),
        ),
      );
    }

    final imageWidget = _isLocalImage
        ? Image.file(File(_imagePath), fit: BoxFit.cover, width: double.infinity, height: 200)
        : CachedNetworkImage(
      imageUrl: _imagePath,
      fit: BoxFit.cover,
      width: double.infinity,
      height: 200,
      errorWidget: (context, url, error) => const Icon(Icons.image_not_supported, size: 60),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: imageWidget,
    );
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final provider = context.read<ProductProvider>();

    final newProduct = Product(
      id: widget.product?.id ?? DateTime.now().millisecondsSinceEpoch % 100000,
      title: _titleController.text.trim(),
      description: _descController.text.trim(),
      price: double.tryParse(_priceController.text.trim()) ?? 0,
      category: _categoryController.text.trim(),
      thumbnail: _imagePath.isEmpty ? 'https://via.placeholder.com/300' : _imagePath,
      images: widget.product?.images ?? [_imagePath],
      rating: widget.product?.rating ?? 0,
      stock: widget.product?.stock ?? 0,
      brand: _brandController.text.trim(),
    );

    if (isAddMode) {
      await provider.addProduct(newProduct);
    } else {
      await provider.updateProduct(newProduct);
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAddMode ? 'Product added successfully' : 'Product updated successfully'),
          backgroundColor: Colors.green.shade600,
        ),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _deleteProduct() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Delete Product'),
        content: const Text('Are you sure you want to delete this item?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await context.read<ProductProvider>().deleteProduct(widget.product!.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: const Text('Product deleted'), backgroundColor: Colors.grey.shade800),
        );
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brandColor = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(isAddMode ? 'Add Product' : (_isEditing ? 'Edit Product' : 'Product Details')),
        actions: [
          if (!isAddMode && !_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => setState(() => _isEditing = true),
            ),
          if (!isAddMode)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: _deleteProduct,
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      SizedBox(width: double.infinity, child: _buildImagePreview()),
                      if (_isEditing)
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: FloatingActionButton.small(
                            heroTag: 'pick_image',
                            onPressed: _pickImage,
                            backgroundColor: brandColor,
                            child: const Icon(Icons.camera_alt_outlined, color: Colors.white),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (!_isEditing && widget.product != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.product!.title,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.amber.shade50, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded, size: 16, color: Colors.amber),
                          Text(widget.product!.rating.toStringAsFixed(1), style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('${widget.product!.brand} • ${widget.product!.category}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                const SizedBox(height: 12),
                Text(
                  '\$${widget.product!.price.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: brandColor),
                ),
                const SizedBox(height: 16),
                Text(widget.product!.description, style: const TextStyle(fontSize: 14, height: 1.5)),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      widget.product!.stock > 0 ? Icons.check_circle : Icons.cancel,
                      size: 16,
                      color: widget.product!.stock > 0 ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.product!.stock > 0 ? '${widget.product!.stock} in stock' : 'Out of stock',
                      style: TextStyle(fontSize: 13, color: widget.product!.stock > 0 ? Colors.green.shade700 : Colors.red),
                    ),
                  ],
                ),
              ] else ...[
                _buildField('Title', _titleController, required: true),
                _buildField('Description', _descController, maxLines: 3),
                _buildField('Price', _priceController, keyboardType: TextInputType.number, required: true),
                _buildField('Brand', _brandController),
                _buildField('Category', _categoryController),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveProduct,
                    child: _isSaving
                        ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : Text(isAddMode ? 'Add Product' : 'Save Changes'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
      String label,
      TextEditingController controller, {
        int maxLines = 1,
        TextInputType keyboardType = TextInputType.text,
        bool required = false,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label),
        validator: required ? (value) => (value == null || value.trim().isEmpty) ? '$label is required' : null : null,
      ),
    );
  }
}