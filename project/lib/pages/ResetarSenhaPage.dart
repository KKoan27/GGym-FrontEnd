import 'package:flutter/material.dart';
import 'package:project/services/user_service.dart';
import 'telaVerificacaoPage.dart';

class ResetarSenhaPage extends StatefulWidget {
  const ResetarSenhaPage({super.key});

  @override
  State<ResetarSenhaPage> createState() => _ResetarSenhaPageState();
}

class _ResetarSenhaPageState extends State<ResetarSenhaPage> {
  final TextEditingController _emailController = TextEditingController();
  final UserServiceClient _userService = UserServiceClient(
    'https://ggym-backend.onrender.com',
  );
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _enviarCodigo() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Digite seu email")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _userService.gerarTokenRecoveryPass(email);
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TelaVerificacao(userEmail: email),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Não foi possível enviar o código: $error")),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background placeholders (opcional, mantive do seu código original)
          SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              children: [
                const SizedBox(height: 80),
                Image.asset(
                  'assets/logo.png',
                  height: 220,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.lock_reset,
                    size: 100,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 40),
                const Text(
                  'Redefinir Senha',
                  style: TextStyle(
                    fontSize: 28,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 60),

                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'E-mail',
                    prefixIcon: Icon(
                      Icons.alternate_email,
                      color: Color(0xFFE50000),
                    ),
                  ),
                ),

                const SizedBox(height: 60),

                ElevatedButton(
                  onPressed: _isLoading ? null : _enviarCodigo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE50000),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    minimumSize: const Size(double.infinity, 50),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Enviar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}
