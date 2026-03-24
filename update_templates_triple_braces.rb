# Run this with: rails runner update_templates_triple_braces.rb

templates = DocumentTemplate.all

templates.each do |template|
  if template.content
    updated_content = template.content.dup
    
    # Replace double braces with triple braces for HTML fields
    html_fields = ['line_items_table', 'payment_history', 'condition_table', 
                   'custom_setup_steps', 'delivery_photos']
    
    html_fields.each do |field|
      updated_content.gsub!("{{#{field}}}", "{{{#{field}}}}")
    end
    
    if updated_content != template.content
      template.update!(content: updated_content)
      puts "Updated template: #{template.name} (#{template.template_type})"
    end
  end
end

puts "\nDone! Updated #{templates.count} templates."
