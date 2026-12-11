"""Turn a picture into a textured GLB with the TRELLIS space (MIT) on Hugging Face.

usage: python3 tool/model3d/make_glb.py <picture> <out.glb> [--seed=N] [--steps=N] [--tex=1024] [--simplify=0.95]
Anonymous runs get no ZeroGPU quota here: the environment holds a Hugging Face token as a network
secret for trellis-community-trellis.hf.space (and huggingface.co), so the run uses that account's quota. Also saves the preview video next to the GLB.
"""
import shutil
import sys

from gradio_client import Client, handle_file

args = [a for a in sys.argv[1:] if not a.startswith('--')]
opt = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--'))
src, out = args
seed = int(opt.get('seed', 1))
steps = int(opt.get('steps', 25))

# Sent as Authorization (gradio_client's own token= goes in x-hf-authorization, which the proxy
# does not fill). The proxy swaps this placeholder for the real Hugging Face token (network secret on the space's host).
c = Client('https://trellis-community-trellis.hf.space/',
           headers={'Authorization': 'Bearer hf_proxy_injected'})
c.predict(api_name='/start_session')
pre = c.predict(handle_file(src), api_name='/preprocess_image')
video, _, glb = c.predict(
    handle_file(pre), [], seed, 7.5, steps, 3.0, steps, 'stochastic',
    float(opt.get('simplify', 0.95)), int(opt.get('tex', 1024)),
    api_name='/generate_and_extract_glb')
shutil.copy(glb, out)
shutil.copy(video['video'], out.rsplit('.', 1)[0] + '_preview.mp4')
print('saved', out)
