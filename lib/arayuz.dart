import 'package:flutter/material.dart';

import 'api_servisi.dart';

enum Rol { kullanici, bot }

class Mesaj {
  const Mesaj(this.rol, this.metin);
  final Rol rol;
  final String metin;
}

class Arayuz extends StatefulWidget {
  const Arayuz({super.key, this.api});

  /// Testlerde sahte bir servis verilebilsin diye dışarıdan alınır.
  final ApiServisi? api;

  @override
  State<Arayuz> createState() => _ArayuzState();
}

class _ArayuzState extends State<Arayuz> {
  late final ApiServisi _api = widget.api ?? ApiServisi();
  final _girdiController = TextEditingController();
  final _scrollController = ScrollController();
  final List<Mesaj> _mesajlar = [
    const Mesaj(Rol.bot,
        'Merhaba! Bilgisayar bilimleriyle ilgili bir soru sorabilirsiniz. Örneğin: "Yığın nedir?"'),
  ];

  bool _baglantiVar = true;
  bool _bekleniyor = false;

  @override
  void initState() {
    super.initState();
    _api.baglantiVarMi().then((varMi) {
      if (mounted) setState(() => _baglantiVar = varMi);
    });
  }

  @override
  void dispose() {
    _girdiController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _mesajGonder() async {
    final girdi = _girdiController.text.trim();
    if (girdi.isEmpty || _bekleniyor) return;

    setState(() {
      _mesajlar.add(Mesaj(Rol.kullanici, girdi));
      _bekleniyor = true;
    });
    _girdiController.clear();
    _enAltaKaydir();

    final cevap = await _api.sor(girdi);
    if (!mounted) return;

    setState(() {
      _mesajlar.add(Mesaj(Rol.bot, cevap));
      _bekleniyor = false;
    });
    _enAltaKaydir();
  }

  void _enAltaKaydir() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _chatBaloncugu(Mesaj mesaj) {
    final kullaniciMi = mesaj.rol == Rol.kullanici;
    final avatar = CircleAvatar(
      backgroundImage: AssetImage(
          kullaniciMi ? 'assets/images/user.png' : 'assets/images/bot.png'),
      radius: 18,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            kullaniciMi ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!kullaniciMi) ...[avatar, const SizedBox(width: 8)],
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 320),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: kullaniciMi ? Colors.indigo[200] : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: kullaniciMi ? const Radius.circular(16) : Radius.zero,
                  bottomRight: kullaniciMi ? Radius.zero : const Radius.circular(16),
                ),
              ),
              child: Text(mesaj.metin, style: const TextStyle(color: Colors.black87)),
            ),
          ),
          if (kullaniciMi) ...[const SizedBox(width: 8), avatar],
        ],
      ),
    );
  }

  Widget _yaziyorGostergesi() {
    return const Padding(
      padding: EdgeInsets.only(left: 52, top: 4, bottom: 4),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
          ),
          SizedBox(width: 8),
          Text('SoruBotu yazıyor...', style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _inputAlani() {
    return Container(
      color: Colors.indigo[800],
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: TextField(
                controller: _girdiController,
                style: const TextStyle(color: Colors.black),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _mesajGonder(),
                decoration: const InputDecoration(
                  hintText: 'Sorunuzu yazın...',
                  hintStyle: TextStyle(color: Colors.black54),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: 'Gönder',
            style: IconButton.styleFrom(backgroundColor: Colors.indigo[500]),
            icon: const Icon(Icons.send, color: Colors.white),
            onPressed: _bekleniyor ? null : _mesajGonder,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.indigo[900],
      appBar: AppBar(
        backgroundColor: Colors.indigo[400],
        title: const Text('SoruBotu', style: TextStyle(color: Colors.white)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!_baglantiVar)
              Container(
                width: double.infinity,
                color: Colors.red[400],
                padding: const EdgeInsets.all(8),
                child: Text(
                  'API\'ye bağlanılamadı (${_api.baseUrl}). Sunucunun çalıştığından emin olun.',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _mesajlar.length + (_bekleniyor ? 1 : 0),
                itemBuilder: (context, index) => index < _mesajlar.length
                    ? _chatBaloncugu(_mesajlar[index])
                    : _yaziyorGostergesi(),
              ),
            ),
            _inputAlani(),
          ],
        ),
      ),
    );
  }
}
