fx_version 'cerulean'
game 'gta5'

lua54 'yes'

author '404verch'
description 'Modern 3D proximity prompts with NUI'
version '1.0.0'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js',
}

shared_scripts {
    'config.lua',
}

client_scripts {
    'client.lua',
}

exports {
    'AddNewPrompt',
    'RemovePrompt',
    'UpdatePrompt',
    'SetPromptEnabled',
}
