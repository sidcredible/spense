import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:get/get.dart';
import '../../controllers/group_controller.dart';
import '../../models/member.dart';
import '../../utils/theme.dart';
import '../../utils/micro_interactions.dart';

class CreateGroupSheet extends StatefulWidget {
  const CreateGroupSheet({super.key});

  @override
  State<CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<CreateGroupSheet> {
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();
  final List<Member> _selectedMembers = [];
  List<Contact> _contacts = [];
  List<Contact> _filtered = [];
  bool _loadingContacts = false;
  bool _hasPermission = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
    _searchController.addListener(_filterContacts);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _loadingContacts = true);
    if (await FlutterContacts.requestPermission(readonly: true)) {
      _hasPermission = true;
      final contacts = await FlutterContacts.getContacts(withProperties: true);
      contacts.sort((a, b) => a.displayName.compareTo(b.displayName));
      setState(() {
        _contacts = contacts;
        _filtered = contacts;
        _loadingContacts = false;
      });
    } else {
      setState(() {
        _hasPermission = false;
        _loadingContacts = false;
      });
    }
  }

  void _filterContacts() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filtered = _contacts;
      } else {
        _filtered = _contacts.where((c) {
          final name = c.displayName.toLowerCase();
          final phones = c.phones.map((p) => p.number).join(' ');
          return name.contains(q) || phones.contains(q);
        }).toList();
      }
    });
  }

  String _contactId(Contact contact) {
    final phone = contact.phones.isNotEmpty ? contact.phones.first.number : '';
    return 'contact_${phone.replaceAll(RegExp(r'[^0-9]'), '')}';
  }

  bool _isSelected(Contact contact) {
    final id = _contactId(contact);
    return _selectedMembers.any((m) => m.id == id);
  }

  void _toggleContact(Contact contact) {
    HapticFeedback.selectionClick();
    final id = _contactId(contact);
    setState(() {
      if (_selectedMembers.any((m) => m.id == id)) {
        _selectedMembers.removeWhere((m) => m.id == id);
      } else {
        final gc = Get.find<GroupController>();
        final color = gc.getColorForIndex(_selectedMembers.length);
        final phone = contact.phones.isNotEmpty ? contact.phones.first.number : null;
        _selectedMembers.add(Member(
          id: id,
          name: contact.displayName,
          phone: phone,
          color: color,
        ));
      }
    });
  }

  void _create() {
    final name = _nameController.text.trim();
    if (name.isEmpty || _selectedMembers.isEmpty) return;

    HapticFeedback.mediumImpact();
    final gc = Get.find<GroupController>();
    gc.createGroup(name, _selectedMembers);
    Navigator.of(context).pop();
    Get.snackbar('Group created', '"$name" with ${_selectedMembers.length + 1} members',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: SpenseColors.surface,
        colorText: SpenseColors.textPrimary,
        margin: const EdgeInsets.all(16));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: SpenseColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: SpenseColors.border, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text('New group', style: Theme.of(context).textTheme.headlineSmall),
                const Spacer(),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Group name (e.g., Flatmates, Trip)'),
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 16),

          if (_selectedMembers.isNotEmpty)
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _selectedMembers.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final m = _selectedMembers[i];
                  return StaggeredSlideIn(
                    index: i,
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _selectedMembers.removeAt(i));
                          },
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: m.color.withOpacity(0.15),
                                child: Text(m.initials, style: TextStyle(color: m.color, fontWeight: FontWeight.w600, fontSize: 13)),
                              ),
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: SpenseColors.negative,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: SpenseColors.surface, width: 2),
                                  ),
                                  child: const Icon(Icons.close, size: 10, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 52,
                          child: Text(
                            m.name.split(' ').first,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 9),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                isDense: true,
                filled: true,
                fillColor: SpenseColors.background,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),

          Expanded(child: _buildContactList()),

          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: PressableScale(
                onTap: _nameController.text.isNotEmpty && _selectedMembers.isNotEmpty ? _create : null,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: _nameController.text.isNotEmpty && _selectedMembers.isNotEmpty
                        ? SpenseColors.primary
                        : SpenseColors.primary.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      _selectedMembers.isEmpty
                          ? 'Select members'
                          : 'Create group (${_selectedMembers.length + 1} members)',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactList() {
    if (_loadingContacts) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!_hasPermission) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.contacts_rounded, size: 48, color: SpenseColors.textMuted.withOpacity(0.5)),
              const SizedBox(height: 12),
              const Text('Contact access needed', style: TextStyle(color: SpenseColors.textSecondary)),
              const SizedBox(height: 8),
              Text(
                'Grant contact permission to add friends to your group.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: _loadContacts, child: const Text('Grant permission')),
            ],
          ),
        ),
      );
    }

    if (_filtered.isEmpty) {
      return Center(
        child: Text(
          _searchController.text.isEmpty ? 'No contacts found' : 'No matching contacts',
          style: const TextStyle(color: SpenseColors.textMuted),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _filtered.length,
      itemBuilder: (context, index) {
        final contact = _filtered[index];
        final phone = contact.phones.isNotEmpty ? contact.phones.first.number : '';
        final selected = _isSelected(contact);

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            radius: 20,
            backgroundColor: selected ? SpenseColors.primary.withOpacity(0.15) : SpenseColors.surfaceLight,
            child: contact.thumbnail != null && contact.thumbnail!.isNotEmpty
                ? ClipOval(child: Image.memory(contact.thumbnail!, width: 40, height: 40, fit: BoxFit.cover))
                : Text(
                    contact.displayName.isNotEmpty ? contact.displayName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: selected ? SpenseColors.primary : SpenseColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
          title: Text(contact.displayName, style: Theme.of(context).textTheme.titleSmall),
          subtitle: phone.isNotEmpty
              ? Text(phone, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: SpenseColors.textMuted))
              : null,
          trailing: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: selected ? SpenseColors.primary : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? SpenseColors.primary : SpenseColors.border,
                width: 2,
              ),
            ),
            child: selected
                ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                : null,
          ),
          onTap: () => _toggleContact(contact),
        );
      },
    );
  }
}
